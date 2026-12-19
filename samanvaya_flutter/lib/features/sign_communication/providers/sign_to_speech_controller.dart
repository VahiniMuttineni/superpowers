import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/feature_view_status.dart';
import '../models/sign_communication_config.dart';
import '../models/sign_recognition_result.dart';
import '../services/communication_tts_service.dart';
import '../services/coordinated_communication_tts_service.dart';
import '../services/sign_communication_exceptions.dart';
import '../services/sign_recognition_service.dart';

/// Controller for limited camera-based ISL gesture recognition and spoken
/// output via [CommunicationTtsService].
///
/// Camera data and detection outputs stay strictly ephemeral in memory.
class SignToSpeechController extends ChangeNotifier {
  SignToSpeechController({
    required this._signRecognitionService,
    required this._ttsService,
    SignCommunicationConfig config = const SignCommunicationConfig(),
    this.minConfidence = 0.65,
    this.maxRecentDetections = 12,
  }) : _config = config,
       _autoSpeak = config.audioAlertsEnabled;

  final SignRecognitionService _signRecognitionService;
  final CommunicationTtsService _ttsService;
  final double minConfidence;
  final int maxRecentDetections;

  SignCommunicationConfig _config;
  SignFeatureStateInfo _statusInfo = const SignFeatureStateInfo.success();
  bool _isInitialized = false;
  bool _isRecognizing = false;
  bool _autoSpeak;
  SignRecognitionResult? _latestResult;
  final List<SignRecognitionResult> _recentDetections = [];
  StreamSubscription<SignRecognitionResult>? _subscription;
  bool _isDisposed = false;

  SignCommunicationConfig get config => _config;
  SignFeatureStateInfo get statusInfo => _statusInfo;
  bool get isRecognizing => _isRecognizing;
  bool get autoSpeak => _autoSpeak;
  List<String> get supportedGestures =>
      _signRecognitionService.supportedGestures;
  SignRecognitionResult? get latestResult => _latestResult;
  List<SignRecognitionResult> get recentDetections =>
      List.unmodifiable(_recentDetections);

  void updateConfig(SignCommunicationConfig newConfig) {
    if (_isDisposed || _config == newConfig) {
      return;
    }
    _config = newConfig;
    if (!newConfig.audioAlertsEnabled && _autoSpeak) {
      _autoSpeak = false;
    }
    _notifySafely();
  }

  void setAutoSpeak(bool enabled) {
    if (_isDisposed || _autoSpeak == enabled) {
      return;
    }
    _autoSpeak = enabled;
    _notifySafely();
  }

  Future<void> initialize() async {
    if (_isDisposed) {
      return;
    }
    _statusInfo = const SignFeatureStateInfo.loading(
      'Preparing camera gesture recognizer...',
    );
    _notifySafely();

    try {
      await _signRecognitionService.initialize();
      _isInitialized = true;
      _statusInfo = const SignFeatureStateInfo.success(
        'Ready for limited ISL gesture recognition.',
      );
    } on SignCommunicationServiceException catch (e) {
      _statusInfo = e.isUnavailable
          ? SignFeatureStateInfo.unavailable(e.message)
          : SignFeatureStateInfo.error(e.message);
    } catch (e) {
      _statusInfo = SignFeatureStateInfo.error(
        'Unable to initialize sign recognition: $e',
      );
    }
    _notifySafely();
  }

  Future<void> startRecognition() async {
    if (_isDisposed) {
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

    _isRecognizing = true;
    _statusInfo = const SignFeatureStateInfo.success(
      'Scanning for starter ISL gestures...',
    );
    _notifySafely();

    try {
      final stream = _signRecognitionService.startRecognition();
      _subscription = stream.listen(
        _handleDetection,
        onError: _handleStreamError,
        onDone: _handleStreamDone,
      );
    } on SignCommunicationServiceException catch (e) {
      _isRecognizing = false;
      _statusInfo = e.isUnavailable
          ? SignFeatureStateInfo.unavailable(e.message)
          : SignFeatureStateInfo.error(e.message);
      _notifySafely();
    } catch (e) {
      _isRecognizing = false;
      _statusInfo = SignFeatureStateInfo.error(
        'Failed to start sign recognition: $e',
      );
      _notifySafely();
    }
  }

  Future<void> stopRecognition() async {
    if (_isDisposed) {
      return;
    }
    await _subscription?.cancel();
    _subscription = null;
    await _signRecognitionService.stopRecognition();
    _isRecognizing = false;
    if (_statusInfo.status == SignFeatureStatus.success) {
      _statusInfo = const SignFeatureStateInfo.success(
        'Gesture recognition paused.',
      );
    }
    _notifySafely();
  }

  Future<void> toggleRecognition() async {
    if (_isRecognizing) {
      await stopRecognition();
    } else {
      await startRecognition();
    }
  }

  Future<void> speakLatestRecognized() async {
    if (_isDisposed) {
      return;
    }
    final latest = _latestResult;
    if (latest == null ||
        !latest.isSupported ||
        latest.confidence < minConfidence ||
        latest.text.trim().isEmpty) {
      return;
    }
    try {
      await _ttsService.speak(latest.text, locale: _config.effectiveLocale);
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
        'Unable to speak recognized sign: $e',
      );
      _notifySafely();
    }
  }

  Future<void> stopSpeaking() async {
    if (_isDisposed) {
      return;
    }
    await _ttsService.stop();
  }

  void clearHistory() {
    if (_isDisposed) {
      return;
    }
    _latestResult = null;
    _recentDetections.clear();
    _notifySafely();
  }

  void _handleDetection(SignRecognitionResult raw) {
    if (_isDisposed) {
      return;
    }

    final meetsConfidence = raw.confidence >= minConfidence;
    final normalized =
        (raw.isSupported && meetsConfidence && raw.text.trim().isNotEmpty)
        ? raw
        : raw.copyWith(text: '', isSupported: false);

    _latestResult = normalized;
    _recentDetections.insert(0, normalized);
    while (_recentDetections.length > maxRecentDetections) {
      _recentDetections.removeLast();
    }

    _statusInfo = const SignFeatureStateInfo.success(
      'Receiving gesture predictions.',
    );
    _notifySafely();

    if (_autoSpeak && normalized.isSupported) {
      unawaited(speakLatestRecognized());
    }
  }

  void _handleStreamError(Object error) {
    if (_isDisposed) {
      return;
    }
    _isRecognizing = false;
    if (error is SignCommunicationServiceException) {
      _statusInfo = error.isUnavailable
          ? SignFeatureStateInfo.unavailable(error.message)
          : SignFeatureStateInfo.error(error.message);
    } else {
      _statusInfo = SignFeatureStateInfo.error(
        'Sign recognition stream failed: $error',
      );
    }
    _notifySafely();
  }

  void _handleStreamDone() {
    if (_isDisposed) {
      return;
    }
    _subscription = null;
    _isRecognizing = false;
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
    unawaited(_subscription?.cancel() ?? Future<void>.value());
    _subscription = null;
    unawaited(_signRecognitionService.stopRecognition());
    unawaited(_ttsService.stop());
    _latestResult = null;
    _recentDetections.clear();
    super.dispose();
  }
}
