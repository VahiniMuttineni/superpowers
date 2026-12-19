import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/feature_view_status.dart';
import '../models/isl_gesture_definition.dart';
import '../models/sign_avatar_playback_state.dart';
import '../models/sign_communication_config.dart';
import '../models/sign_token.dart';
import '../services/bundled_text_to_sign_service.dart';
import '../services/isl_gesture_library.dart';
import '../services/keyframed_sign_avatar_service.dart';
import '../services/mock_sign_avatar_service.dart';
import '../services/mock_text_to_sign_service.dart';
import '../services/pending_review_drafts.dart';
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
  List<PendingReviewDraft> _activePendingDrafts = const [];
  final List<SignSequenceResult> _recentSequences = [];
  double _playbackSpeed = 1.0;
  String _cameraViewMode = 'upperBody';
  bool _isDisposed = false;

  SignCommunicationConfig get config => _config;
  SignFeatureStateInfo get statusInfo => _statusInfo;
  String get inputText => _inputText;
  SignSequenceResult? get lastResult => _lastResult;
  SignToken? get latestUnsupportedToken => _latestUnsupportedToken;
  bool get allowFingerspellingFallback => _allowFingerspellingFallback;
  List<String> get fingerspelledWords => _fingerspelledWords;
  List<SignToken> get playbackTokens => _playbackTokens;
  List<PendingReviewDraft> get activePendingDrafts => _activePendingDrafts;
  bool get hasActivePendingDraft => _activePendingDrafts.isNotEmpty;
  bool get usedFingerspellingFallback => _fingerspelledWords.isNotEmpty;
  bool get canReplay => _playbackTokens.isNotEmpty;
  bool get isMockMode => _textToSignService is MockTextToSignService;
  bool get isClipPackUnavailable =>
      _textToSignService is BundledTextToSignService &&
      !_textToSignService.isAnimationPackAvailable;
  bool get isFingerspellingAvailable =>
      _textToSignService is BundledTextToSignService &&
      _textToSignService.supportedAlphabets.isNotEmpty;
  double get playbackSpeed => _playbackSpeed;
  int get interSignPauseMs {
    final avatar = _signAvatarService;
    if (avatar is KeyframedSignAvatarService) {
      return avatar.interSignPauseMs;
    }
    return 150;
  }

  String get cameraViewMode => _cameraViewMode;
  List<String> get skippedPunctuation {
    final src = _lastResult?.sourceText ?? '';
    if (src.trim().isEmpty) {
      return const [];
    }
    return BundledTextToSignService.extractSkippedPunctuation(src);
  }

  IslGestureLibrary get gestureLibrary =>
      IslGestureLibrary.fromTextToSignService(_textToSignService);

  /// Separates vocabulary mapping, animation asset availability, and
  /// independent ISL signer validation for every token in [lastResult].
  List<SignTokenResolution> get tokenResolutions {
    final result = _lastResult;
    if (result == null) {
      return const [];
    }
    final words = result.tokens
        .map((t) => t.gloss.trim().toLowerCase().replaceAll('_', ' '))
        .toList(growable: false);
    final resolutions = List<SignTokenResolution?>.filled(
      result.tokens.length,
      null,
    );
    var i = 0;
    while (i < result.tokens.length) {
      if (!result.tokens[i].isSupported) {
        final match = PendingReviewDrafts.matchPhraseAt(words, i);
        if (match != null) {
          for (var k = 0; k < match.consumedWordCount; k++) {
            final idx = i + k;
            resolutions[idx] = SignTokenResolution(
              token: result.tokens[idx],
              mappingStatus: IslMappingStatus.mappedToGloss,
              animationStatus: AnimationAssetStatus.availableAndLoadable,
              validationStatus: IslValidationStatus.pendingReview,
              summaryStatus: IslGestureValidationStatus.pendingReviewDraft,
              explanation:
                  '${match.draft.reviewBannerLabel}. '
                  '${match.draft.sourceName} draft chunk "${match.draft.gloss}" — '
                  'not yet validated by a fluent ISL signer.',
            );
          }
          i += match.consumedWordCount;
          continue;
        }
      }
      resolutions[i] = IslGestureLibrary.resolveToken(
        result.tokens[i],
        isMockMode: isMockMode,
        usesFingerspellingFallback:
            usedFingerspellingFallback && !result.tokens[i].isSupported,
        isClipPackExcluded: isClipPackUnavailable,
        isSignerValidated: _isTokenSignerValidated(result.tokens[i]),
        sourceWord: words[i],
      );
      i++;
    }
    return [for (final r in resolutions) r!];
  }

  bool _isTokenSignerValidated(SignToken token) {
    final svc = _textToSignService;
    if (svc is BundledTextToSignService) {
      for (final entry in svc.wordEntries) {
        if (entry.gloss == token.gloss && entry.assetPath == token.assetPath) {
          return entry.isSignerValidated;
        }
      }
      for (final entry in svc.alphabetEntries) {
        if (entry.letter == token.gloss && entry.assetPath == token.assetPath) {
          return entry.isSignerValidated;
        }
      }
    }
    return false;
  }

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
    _activePendingDrafts = const [];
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
    final matchedDrafts = <PendingReviewDraft>[];
    final seenDraftIds = <String>{};

    final normalizedWords = sequence.tokens
        .map((t) => t.gloss.trim().toLowerCase().replaceAll('_', ' '))
        .toList(growable: false);

    var i = 0;
    while (i < sequence.tokens.length) {
      final token = sequence.tokens[i];
      // Verified word-sign animations always take priority.
      if (token.isSupported) {
        resolvedTokens.add(token);
        i++;
        continue;
      }

      // Separate longest-phrase draft preview lookup: keeps
      // `token.isSupported == false` in production `SignSequenceResult` while
      // allowing multi-word Pending Review playback (e.g. "thank you", "good morning").
      final phraseMatch = PendingReviewDrafts.matchPhraseAt(normalizedWords, i);
      if (phraseMatch != null) {
        final draft = phraseMatch.draft;
        resolvedTokens.add(
          SignToken(
            gloss: draft.gloss,
            assetPath: null,
            durationMs: draft.durationMs,
            isSupported: false,
          ),
        );
        if (seenDraftIds.add(draft.gestureId)) {
          matchedDrafts.add(draft);
        }
        i += phraseMatch.consumedWordCount;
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
          i++;
          continue;
        }
      }

      resolvedTokens.add(token);
      i++;
    }

    _playbackTokens = List.unmodifiable(resolvedTokens);
    _fingerspelledWords = List.unmodifiable(fingerspelled);
    _activePendingDrafts = List.unmodifiable(matchedDrafts);

    _updatePrePlaybackStatus(sequence, fingerspelled, matchedDrafts);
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
      _updatePrePlaybackStatus(
        result,
        _fingerspelledWords,
        _activePendingDrafts,
      );
    }
    _notifySafely();
    await _startAvatarPlayback();
  }

  Future<void> pausePlayback() => _signAvatarService.pause();

  Future<void> resumePlayback() => _signAvatarService.resume();

  Future<void> stopPlayback() => _signAvatarService.stop();

  /// Plays the paused sequence, replays the queued sequence, or translates and
  /// plays the current input text using the active [SignAvatarService].
  Future<void> playCurrentOrQueued() async {
    if (_isDisposed) {
      return;
    }
    if (playbackState.status == SignAvatarPlaybackStatus.paused) {
      await resumePlayback();
      return;
    }
    if (_playbackTokens.isNotEmpty) {
      await replayLast();
      return;
    }
    if (_inputText.trim().isNotEmpty) {
      await convertAndPlay(_inputText);
    }
  }

  /// Updates playback speed (`0.25x` to `2.0x`) directly on the active avatar
  /// service.
  Future<void> setPlaybackSpeed(double speed) async {
    if (_isDisposed) {
      return;
    }
    final clamped = speed.clamp(0.25, 2.0).toDouble();
    _playbackSpeed = clamped;
    final avatar = _signAvatarService;
    if (avatar is KeyframedSignAvatarService) {
      await avatar.setPlaybackSpeed(clamped);
    } else if (avatar is MockSignAvatarService) {
      await avatar.setPlaybackSpeed(clamped);
    }
    _notifySafely();
  }

  /// Updates the inter-sign pause duration (`0` to `1500 ms`) on the active
  /// [KeyframedSignAvatarService].
  void setInterSignPauseMs(int pauseMs) {
    if (_isDisposed) {
      return;
    }
    final clamped = pauseMs.clamp(0, 1500);
    final avatar = _signAvatarService;
    if (avatar is KeyframedSignAvatarService) {
      avatar.setInterSignPauseMs(clamped);
    }
    _notifySafely();
  }

  /// Updates the active Three.js camera preset (`fullBody`, `upperBody`,
  /// `handsCloseup`).
  Future<void> setCameraViewMode(String mode) async {
    if (_isDisposed) {
      return;
    }
    _cameraViewMode = mode;
    final avatar = _signAvatarService;
    if (avatar is KeyframedSignAvatarService) {
      await avatar.setCameraView(mode);
    }
    _notifySafely();
  }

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
    _activePendingDrafts = const [];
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
    List<PendingReviewDraft> pendingDrafts,
  ) {
    final textToSignService = _textToSignService;
    final clipPackUnavailable =
        textToSignService is BundledTextToSignService &&
        !textToSignService.isAnimationPackAvailable;

    if (pendingDrafts.isNotEmpty) {
      final names = pendingDrafts.map((d) => d.gloss).join(', ');
      _statusInfo = SignFeatureStateInfo.success(
        '${PendingReviewDrafts.pendingBannerLabel}: previewing draft '
        '$names clip from AI4Bharat INCLUDE (CC BY 4.0). Not marked '
        'Supported or Verified.',
      );
      return;
    }

    if (_playbackTokens.every((t) => !t.isSupported)) {
      _statusInfo = SignFeatureStateInfo.unavailable(
        clipPackUnavailable
            ? (textToSignService.availabilityMessage ??
                  BundledTextToSignService.defaultUnavailableMessage)
            : 'No licensed, validated ISL animation is available for "${sequence.sourceText}". Showing text fallback only — no gesture was performed.',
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
      final avatar = _signAvatarService;
      if (avatar is KeyframedSignAvatarService &&
          _activePendingDrafts.isNotEmpty) {
        await avatar.playSequence(
          _playbackTokens,
          pendingReviewClips: {
            for (final draft in _activePendingDrafts)
              draft.gloss.toUpperCase(): draft.buildClip(),
          },
        );
      } else {
        await avatar.playSequence(_playbackTokens);
      }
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
