import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/caption_segment.dart';
import '../models/feature_view_status.dart';
import '../models/sign_communication_config.dart';
import '../services/communication_tts_service.dart';
import '../services/coordinated_communication_tts_service.dart';
import '../services/mock_communication_tts_service.dart';
import '../services/mock_speech_to_text_service.dart';
import '../services/sign_communication_exceptions.dart';
import '../services/speech_to_text_service.dart';

/// Controller for Live Captions (STT) and spoken quick-reply output (TTS).
///
/// All caption segments remain strictly ephemeral in memory and are cleared
/// when [clearCaptions] or [dispose] is called.
class CaptionsController extends ChangeNotifier {
  CaptionsController({
    required this._speechToTextService,
    required this._ttsService,
    this._config = const SignCommunicationConfig(),
    this.maxRetainedSegments = 25,
  }) {
    _speechToTextService.isListening.addListener(_onServiceListeningChanged);
    _attachTtsListener();
  }

  final SpeechToTextService _speechToTextService;
  final CommunicationTtsService _ttsService;
  final int maxRetainedSegments;

  SignCommunicationConfig _config;
  SignFeatureStateInfo _statusInfo = const SignFeatureStateInfo.success();
  final List<CaptionSegment> _finalSegments = [];
  CaptionSegment? _activeInterimSegment;
  StreamSubscription<CaptionSegment>? _subscription;
  VoidCallback? _detachTtsListener;
  bool _isInitialized = false;
  bool _isPreparingSpeech = false;
  bool _isDisposed = false;
  String _typedMessage = '';

  SignCommunicationConfig get config => _config;
  SignFeatureStateInfo get statusInfo => _statusInfo;
  bool get isListening => _speechToTextService.isListening.value;
  bool get isMockSpeechService =>
      _speechToTextService is MockSpeechToTextService;
  bool get isSimulated => isMockSpeechService;
  bool get isPreparingSpeech => _isPreparingSpeech;
  bool get isSpeaking {
    final tts = _ttsService;
    if (tts is CoordinatedCommunicationTtsService) {
      return tts.isSpeakingOwned;
    }
    if (tts is MockCommunicationTtsService) {
      return tts.isSpeaking.value;
    }
    return false;
  }

  List<CaptionSegment> get finalSegments => List.unmodifiable(_finalSegments);
  CaptionSegment? get activeInterimSegment => _activeInterimSegment;
  String get typedMessage => _typedMessage;
  bool get hasCaptions =>
      _finalSegments.isNotEmpty || _activeInterimSegment != null;

  void updateConfig(SignCommunicationConfig newConfig) {
    if (_isDisposed || _config == newConfig) {
      return;
    }
    final captionsJustDisabled =
        _config.captionsEnabled && !newConfig.captionsEnabled;
    _config = newConfig;
    if (captionsJustDisabled && isListening) {
      unawaited(stopListening());
    }
    _notifySafely();
  }

  void setTypedMessage(String value) {
    if (_isDisposed || _typedMessage == value) {
      return;
    }
    _typedMessage = value;
    _notifySafely();
  }

  Future<void> initialize() async {
    if (_isDisposed) {
      return;
    }
    _statusInfo = const SignFeatureStateInfo.loading(
      'Preparing live caption engine...',
    );
    _notifySafely();

    try {
      await _speechToTextService.initialize(locale: _config.effectiveLocale);
      _isInitialized = true;
      _statusInfo = const SignFeatureStateInfo.success(
        'Ready for live captions.',
      );
    } on SignCommunicationServiceException catch (e) {
      _statusInfo = e.isUnavailable
          ? SignFeatureStateInfo.unavailable(e.message)
          : SignFeatureStateInfo.error(e.message);
    } catch (e) {
      _statusInfo = SignFeatureStateInfo.error(
        'Unable to initialize live captions: $e',
      );
    }
    _notifySafely();
  }

  Future<void> startListening() async {
    if (_isDisposed) {
      return;
    }
    if (!_config.captionsEnabled) {
      _statusInfo = const SignFeatureStateInfo.unavailable(
        'Live captions are currently turned off in accessibility preferences.',
      );
      _notifySafely();
      return;
    }

    if (!_isInitialized) {
      await initialize();
      if (_isDisposed ||
          _statusInfo.status == SignFeatureStatus.error ||
          _statusInfo.status == SignFeatureStatus.unavailable) {
        return;
      }
    }

    await _subscription?.cancel();
    _subscription = null;

    if (!isMockSpeechService) {
      _statusInfo = const SignFeatureStateInfo.success(
        'Listening for speech...',
      );
      _notifySafely();
    }

    try {
      final stream = _speechToTextService.startListening(
        locale: _config.effectiveLocale,
      );
      _subscription = stream.listen(
        _handleCaptionSegment,
        onError: _handleStreamError,
        onDone: _handleStreamDone,
      );
    } on SignCommunicationServiceException catch (e) {
      _statusInfo = e.isUnavailable
          ? SignFeatureStateInfo.unavailable(e.message)
          : SignFeatureStateInfo.error(e.message);
      _notifySafely();
    } catch (e) {
      _statusInfo = SignFeatureStateInfo.error(
        'Failed to start live captions: $e',
      );
      _notifySafely();
    }
  }

  Future<void> stopListening() async {
    if (_isDisposed) {
      return;
    }
    final sub = _subscription;
    _subscription = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
    await _speechToTextService.stopListening();
    if (_activeInterimSegment != null) {
      _appendFinalSegment(_activeInterimSegment!.copyWith(isFinal: true));
      _activeInterimSegment = null;
    }
    if (_statusInfo.status == SignFeatureStatus.success) {
      _statusInfo = const SignFeatureStateInfo.success('Listening stopped.');
    }
    _notifySafely();
  }

  Future<void> toggleListening() async {
    if (isListening) {
      await stopListening();
    } else {
      await startListening();
    }
  }

  /// Clears all ephemeral captions from memory.
  void clearCaptions() {
    if (_isDisposed) {
      return;
    }
    _finalSegments.clear();
    _activeInterimSegment = null;
    if (_statusInfo.status == SignFeatureStatus.success &&
        _statusInfo.message == 'Receiving live captions.') {
      _statusInfo = const SignFeatureStateInfo.success();
    }
    _notifySafely();
  }

  Future<void> speakTypedMessage([String? overrideText]) async {
    if (_isDisposed) {
      return;
    }
    final text = (overrideText ?? _typedMessage).trim();
    if (text.isEmpty) {
      return;
    }
    _isPreparingSpeech = true;
    _notifySafely();
    try {
      await _ttsService.speak(text, locale: _config.effectiveLocale);
      final outcomeStatus = coordinatedSpeechStatusInfo(_ttsService);
      if (outcomeStatus != null) {
        _statusInfo = outcomeStatus;
        _notifySafely();
      }
    } on SignCommunicationServiceException catch (e) {
      _statusInfo = e.isUnavailable
          ? SignFeatureStateInfo.unavailable(e.message)
          : SignFeatureStateInfo.error(e.message);
      _notifySafely();
    } catch (e) {
      _statusInfo = SignFeatureStateInfo.error(
        'Unable to speak typed message: $e',
      );
      _notifySafely();
    } finally {
      _isPreparingSpeech = false;
      _notifySafely();
    }
  }

  Future<void> stopSpeaking() async {
    if (_isDisposed) {
      return;
    }
    await _ttsService.stop();
  }

  void _handleCaptionSegment(CaptionSegment segment) {
    if (_isDisposed || _subscription == null) {
      return;
    }
    _statusInfo = const SignFeatureStateInfo.success(
      'Receiving live captions.',
    );
    if (segment.isFinal) {
      _activeInterimSegment = null;
      _appendFinalSegment(segment);
    } else {
      _activeInterimSegment = segment;
    }
    _notifySafely();
  }

  void _appendFinalSegment(CaptionSegment segment) {
    if (segment.text.trim().isEmpty) {
      return;
    }
    _finalSegments.add(segment);
    while (_finalSegments.length > maxRetainedSegments) {
      _finalSegments.removeAt(0);
    }
  }

  void _handleStreamError(Object error) {
    if (_isDisposed) {
      return;
    }
    _activeInterimSegment = null;
    if (error is SignCommunicationServiceException) {
      _statusInfo = error.isUnavailable
          ? SignFeatureStateInfo.unavailable(error.message)
          : SignFeatureStateInfo.error(error.message);
    } else {
      _statusInfo = SignFeatureStateInfo.error(
        'Live caption stream failed: $error',
      );
    }
    _notifySafely();
  }

  void _handleStreamDone() {
    if (_isDisposed) {
      return;
    }
    _subscription = null;
    if (_activeInterimSegment != null) {
      _appendFinalSegment(_activeInterimSegment!.copyWith(isFinal: true));
      _activeInterimSegment = null;
    }
    if (_statusInfo.status == SignFeatureStatus.success &&
        _statusInfo.message == 'Listening for speech...') {
      _statusInfo = const SignFeatureStateInfo.success('Listening stopped.');
    }
    _notifySafely();
  }

  void _attachTtsListener() {
    final tts = _ttsService;
    if (tts is CoordinatedCommunicationTtsService) {
      final listenable = tts.coordinatorState;
      listenable.addListener(_onTtsStateChanged);
      _detachTtsListener = () => listenable.removeListener(_onTtsStateChanged);
    } else if (tts is MockCommunicationTtsService) {
      final listenable = tts.isSpeaking;
      listenable.addListener(_onTtsStateChanged);
      _detachTtsListener = () => listenable.removeListener(_onTtsStateChanged);
    }
  }

  void _onTtsStateChanged() {
    _notifySafely();
  }

  void _onServiceListeningChanged() {
    _notifySafely();
  }

  void _notifySafely() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _detachTtsListener?.call();
    _detachTtsListener = null;
    _speechToTextService.isListening.removeListener(_onServiceListeningChanged);
    unawaited(_subscription?.cancel() ?? Future<void>.value());
    _subscription = null;
    unawaited(_speechToTextService.stopListening());
    unawaited(_ttsService.stop());
    _finalSegments.clear();
    _activeInterimSegment = null;
    super.dispose();
  }
}
