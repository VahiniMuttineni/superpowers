import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/feature_view_status.dart';
import '../models/sign_avatar_playback_state.dart';
import '../models/sign_communication_config.dart';
import '../models/sign_token.dart';
import '../services/bundled_text_to_sign_service.dart';
import '../services/mock_text_to_sign_service.dart';
import '../services/sign_avatar_service.dart';
import '../services/sign_communication_exceptions.dart';
import '../services/text_to_sign_service.dart';

/// Controller coordinating Text-to-ISL gloss conversion and 3D avatar playback.
class TextToSignController extends ChangeNotifier {
  TextToSignController({
    required this._textToSignService,
    required this._signAvatarService,
    this._config = const SignCommunicationConfig(),
    this._allowFingerspellingFallback = false,
  }) {
    _signAvatarService.playbackState.addListener(_onAvatarStateChanged);
  }

  static const int _maxRecentSequences = 5;

  final TextToSignService _textToSignService;
  final SignAvatarService _signAvatarService;

  SignCommunicationConfig _config;
  SignFeatureStateInfo _statusInfo = const SignFeatureStateInfo.success();
  String _inputText = '';
  SignSequenceResult? _lastResult;
  SignToken? _latestUnsupportedToken;
  bool _allowFingerspellingFallback;
  List<String> _fingerspelledWords = const [];
  List<SignToken> _playbackTokens = const [];
  final List<SignSequenceResult> _recentSequences = [];
  bool _isDisposed = false;

  SignCommunicationConfig get config => _config;
  SignFeatureStateInfo get statusInfo => _statusInfo;
  String get inputText => _inputText;
  SignSequenceResult? get lastResult => _lastResult;
  SignToken? get latestUnsupportedToken => _latestUnsupportedToken;
  bool get allowFingerspellingFallback => _allowFingerspellingFallback;
  List<String> get fingerspelledWords => _fingerspelledWords;
  List<SignToken> get playbackTokens => _playbackTokens;
  bool get usedFingerspellingFallback => _fingerspelledWords.isNotEmpty;
  bool get canReplay => _playbackTokens.isNotEmpty;
  bool get isMockMode => _textToSignService is MockTextToSignService;
  bool get isClipPackUnavailable =>
      _textToSignService is BundledTextToSignService &&
      !_textToSignService.isAnimationPackAvailable;

  /// Ephemeral in-memory history of recent translations in the active session.
  /// Never persisted to disk or synced to backend storage.
  List<SignSequenceResult> get recentSequences =>
      List.unmodifiable(_recentSequences);

  List<String> get supportedVocabulary =>
      _textToSignService.supportedVocabulary;
  SignAvatarService get avatarService => _signAvatarService;
  SignAvatarPlaybackState get playbackState =>
      _signAvatarService.playbackState.value;

  void setAllowFingerspellingFallback(bool enabled) {
    if (_isDisposed || _allowFingerspellingFallback == enabled) {
      return;
    }
    _allowFingerspellingFallback = enabled;
    _notifySafely();
  }

  void updateConfig(SignCommunicationConfig newConfig) {
    if (_isDisposed || _config == newConfig) {
      return;
    }
    _config = newConfig;
    _notifySafely();
  }

  void setInputText(String value) {
    if (_isDisposed || _inputText == value) {
      return;
    }
    _inputText = value;
    _notifySafely();
  }

  Future<void> initialize() async {
    if (_isDisposed) {
      return;
    }
    _statusInfo = const SignFeatureStateInfo.loading(
      'Loading 3D ISL avatar assets...',
    );
    _notifySafely();

    try {
      await _signAvatarService.preloadAssets();
      final textToSignService = _textToSignService;
      if (textToSignService is BundledTextToSignService &&
          !textToSignService.isAnimationPackAvailable) {
        _statusInfo = SignFeatureStateInfo.unavailable(
          textToSignService.availabilityMessage ??
              BundledTextToSignService.defaultUnavailableMessage,
        );
      } else {
        _statusInfo = const SignFeatureStateInfo.success(
          '3D ISL avatar ready.',
        );
      }
    } on SignCommunicationServiceException catch (e) {
      _statusInfo = e.isUnavailable
          ? SignFeatureStateInfo.unavailable(e.message)
          : SignFeatureStateInfo.error(e.message);
    } catch (e) {
      _statusInfo = SignFeatureStateInfo.error(
        'Unable to load ISL avatar assets: $e',
      );
    }
    _notifySafely();
  }

  Future<void> convertAndPlay([String? overrideText]) async {
    if (_isDisposed) {
      return;
    }
    final text = (overrideText ?? _inputText).trim();
    if (overrideText != null) {
      _inputText = overrideText;
    }
    if (text.isEmpty) {
      _statusInfo = const SignFeatureStateInfo.error(
        'Enter a word or phrase to convert to ISL signs.',
        canRetry: false,
      );
      _notifySafely();
      return;
    }

    _latestUnsupportedToken = null;
    _fingerspelledWords = const [];
    final sequence = _textToSignService.convert(
      text,
      locale: _config.effectiveLocale,
    );
    _lastResult = sequence;

    if (sequence.tokens.isEmpty) {
      _playbackTokens = const [];
      _statusInfo = const SignFeatureStateInfo.unavailable(
        'No signable words found in the entered text.',
      );
      _notifySafely();
      return;
    }

    _recordRecentSequence(sequence);

    final resolvedTokens = <SignToken>[];
    final fingerspelled = <String>[];

    for (final token in sequence.tokens) {
      // Verified word-sign animations always take priority.
      if (token.isSupported) {
        resolvedTokens.add(token);
        continue;
      }

      if (_allowFingerspellingFallback &&
          _textToSignService is BundledTextToSignService) {
        final fallback = _textToSignService.buildFingerspellingFallback(
          token.gloss,
        );
        if (fallback.tokens.isNotEmpty) {
          resolvedTokens.addAll(fallback.tokens);
          fingerspelled.add(token.gloss);
          continue;
        }
      }

      resolvedTokens.add(token);
    }

    _playbackTokens = List.unmodifiable(resolvedTokens);
    _fingerspelledWords = List.unmodifiable(fingerspelled);

    _updatePrePlaybackStatus(sequence, fingerspelled);
    _notifySafely();

    await _startAvatarPlayback();
  }

  /// Replays the most recently converted ISL token sequence without re-parsing.
  Future<void> replayLast() async {
    if (_isDisposed || _playbackTokens.isEmpty) {
      return;
    }
    _latestUnsupportedToken = null;
    final result = _lastResult;
    if (result != null) {
      _updatePrePlaybackStatus(result, _fingerspelledWords);
    }
    _notifySafely();
    await _startAvatarPlayback();
  }

  Future<void> pausePlayback() => _signAvatarService.pause();

  Future<void> resumePlayback() => _signAvatarService.resume();

  Future<void> stopPlayback() => _signAvatarService.stop();

  void recordUnsupportedToken(SignToken token) {
    if (_isDisposed || _latestUnsupportedToken == token) {
      return;
    }
    _latestUnsupportedToken = token;
    _notifySafely();
  }

  void clearRecentSequences() {
    if (_isDisposed || _recentSequences.isEmpty) {
      return;
    }
    _recentSequences.clear();
    _notifySafely();
  }

  Future<void> clear() async {
    if (_isDisposed) {
      return;
    }
    _inputText = '';
    _lastResult = null;
    _latestUnsupportedToken = null;
    _fingerspelledWords = const [];
    _playbackTokens = const [];
    await _signAvatarService.stop();
    _statusInfo = const SignFeatureStateInfo.success();
    _notifySafely();
  }

  void _recordRecentSequence(SignSequenceResult sequence) {
    final normalized = sequence.sourceText.trim().toLowerCase();
    _recentSequences.removeWhere(
      (existing) => existing.sourceText.trim().toLowerCase() == normalized,
    );
    _recentSequences.insert(0, sequence);
    if (_recentSequences.length > _maxRecentSequences) {
      _recentSequences.removeRange(
        _maxRecentSequences,
        _recentSequences.length,
      );
    }
  }

  void _updatePrePlaybackStatus(
    SignSequenceResult sequence,
    List<String> fingerspelled,
  ) {
    final textToSignService = _textToSignService;
    final clipPackUnavailable =
        textToSignService is BundledTextToSignService &&
        !textToSignService.isAnimationPackAvailable;

    if (clipPackUnavailable && _playbackTokens.every((t) => !t.isSupported)) {
      _statusInfo = SignFeatureStateInfo.unavailable(
        textToSignService.availabilityMessage ??
            BundledTextToSignService.defaultUnavailableMessage,
      );
    } else if (fingerspelled.isNotEmpty) {
      _statusInfo = SignFeatureStateInfo.success(
        'Playing matched starter words with A–Z fingerspelling fallback for '
        'unsupported word(s): ${sequence.unsupportedWords.join(', ')}. '
        'Fingerspelling is letter spelling, not a grammatical ISL sentence.',
      );
    } else if (sequence.hasUnsupportedWords) {
      _statusInfo = SignFeatureStateInfo.success(
        isMockMode
            ? 'Showing simulated starter ISL tokens (${sequence.unsupportedWords.length} word(s) shown with text fallback).'
            : 'Playing matched starter ISL tokens (${sequence.unsupportedWords.length} word(s) shown with text fallback).',
      );
    } else {
      _statusInfo = SignFeatureStateInfo.success(
        isMockMode
            ? 'Showing simulated starter ISL token sequence (not fluent sentence translation).'
            : 'Playing matched starter ISL token sequence (independent ISL review pending).',
      );
    }
  }

  Future<void> _startAvatarPlayback() async {
    try {
      await _signAvatarService.playSequence(_playbackTokens);
    } on SignCommunicationServiceException catch (e) {
      _statusInfo = e.isUnavailable
          ? SignFeatureStateInfo.unavailable(e.message)
          : SignFeatureStateInfo.error(e.message);
      _notifySafely();
    } catch (e) {
      _statusInfo = SignFeatureStateInfo.error('Avatar playback failed: $e');
      _notifySafely();
    }
  }

  void _onAvatarStateChanged() {
    if (_isDisposed) {
      return;
    }
    final state = _signAvatarService.playbackState.value;
    if (state.status == SignAvatarPlaybackStatus.error) {
      final message =
          state.errorMessage ?? '3D avatar playback encountered an error.';
      _statusInfo = state.isUnavailable
          ? SignFeatureStateInfo.unavailable(message)
          : SignFeatureStateInfo.error(message);
    } else if (state.status == SignAvatarPlaybackStatus.unsupportedFallback &&
        state.activeToken != null) {
      _latestUnsupportedToken = state.activeToken;
    }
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
    _recentSequences.clear();
    _signAvatarService.playbackState.removeListener(_onAvatarStateChanged);
    unawaited(_signAvatarService.stop());
    super.dispose();
  }
}
