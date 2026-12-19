import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/isl_animation_clip.dart';
import '../models/sign_avatar_playback_state.dart';
import '../models/sign_token.dart';
import 'humanoid_avatar_config.dart';
import 'isl_animation_loader.dart';
import 'sign_avatar_renderer_adapter.dart';
import 'sign_avatar_service.dart';
import 'sign_communication_exceptions.dart';
import 'webview_avatar_renderer_adapter.dart';

/// Phase 2B / Stage B [SignAvatarService] driving sequential keyframed
/// playback through a [SignAvatarRendererAdapter] while explicitly handling
/// unsupported words, neutral resets between signs, pause/resume/stop, and
/// accessible errors.
class KeyframedSignAvatarService implements SignAvatarService {
  KeyframedSignAvatarService({
    required this._rendererAdapter,
    this._animationLoader = const IslAnimationLoader(),
    this.avatarAssetPath = HumanoidAvatarAssets.realisticAvatarPath,
    this.defaultPoseAssetPath = 'assets/sign_animations/default_pose.json',
    List<String>? supportedVocabulary,
    this.unsupportedHoldDuration = const Duration(milliseconds: 900),
    this.interSignPause = const Duration(milliseconds: 150),
    this.reduceMotion = false,
    IslAnimationClip? preloadedDefaultPose,
  }) : _supportedVocabulary = List.unmodifiable(
         supportedVocabulary ?? const <String>[],
       ),
       _defaultPose = preloadedDefaultPose;

  final SignAvatarRendererAdapter _rendererAdapter;
  final IslAnimationLoader _animationLoader;
  final String avatarAssetPath;
  final String defaultPoseAssetPath;
  final List<String> _supportedVocabulary;
  final Duration unsupportedHoldDuration;
  Duration interSignPause;
  bool reduceMotion;

  final ValueNotifier<SignAvatarPlaybackState> _playbackState =
      ValueNotifier<SignAvatarPlaybackState>(
        const SignAvatarPlaybackState.idle(),
      );

  final Map<String, IslAnimationClip> _clipCache = {};
  IslAnimationClip? _defaultPose;
  bool _isPreloaded = false;
  bool _isPaused = false;
  bool _isDemoPoseActive = false;
  bool _disposed = false;
  double _playbackSpeed = 1.0;
  int _runId = 0;
  Set<String> _activePendingDraftGlosses = const {};
  Completer<void>? _pauseCompleter;

  @override
  List<String> get supportedVocabulary => _supportedVocabulary;

  @override
  ValueListenable<SignAvatarPlaybackState> get playbackState => _playbackState;

  bool get isRendererReady => _rendererAdapter.isReady;
  double get playbackSpeed => _playbackSpeed;
  int get interSignPauseMs => interSignPause.inMilliseconds;

  /// Notifies host widgets when the renderer registers its platform view.
  ValueListenable<int> get rendererViewRevision =>
      _rendererAdapter.viewRevision;

  /// Checks whether the bundled default-pose animation asset exists and parses
  /// cleanly in the active [AssetBundle].
  Future<bool> hasAvailableClipPack() async {
    if (_defaultPose != null) {
      return true;
    }
    return _animationLoader.hasAsset(defaultPoseAssetPath);
  }

  /// Optional live 3D WebView/WebGL viewport widget from the active renderer.
  Widget? buildRendererView({Key? key}) => _rendererAdapter.buildView(key: key);

  @override
  Future<void> preloadAssets() async {
    if (_disposed) {
      return;
    }
    _emit(
      const SignAvatarPlaybackState(status: SignAvatarPlaybackStatus.loading),
    );
    try {
      final defaultPose =
          _defaultPose ?? await _animationLoader.loadClip(defaultPoseAssetPath);
      _defaultPose = defaultPose;
      await _rendererAdapter.initialize(
        avatarAssetPath: avatarAssetPath,
        defaultPose: defaultPose,
      );
      _isPreloaded = true;
      _emit(const SignAvatarPlaybackState.idle());
    } on SignCommunicationServiceException catch (e) {
      _isPreloaded = false;
      final normalizedMessage = e.message.contains(defaultPoseAssetPath)
          ? 'Bundled ISL keyframe animations are unavailable '
                '("$defaultPoseAssetPath" missing or excluded pending licensing verification).'
          : e.message;
      _emit(
        SignAvatarPlaybackState(
          status: SignAvatarPlaybackStatus.error,
          errorMessage: normalizedMessage,
          isUnavailable: e.isUnavailable || normalizedMessage != e.message,
        ),
      );
      if (normalizedMessage != e.message) {
        throw SignCommunicationServiceException(
          normalizedMessage,
          isUnavailable: true,
        );
      }
      rethrow;
    } catch (e) {
      _isPreloaded = false;
      final message = 'Failed to initialize 3D ISL avatar renderer: $e';
      _emit(
        SignAvatarPlaybackState(
          status: SignAvatarPlaybackStatus.error,
          errorMessage: message,
          isUnavailable: true,
        ),
      );
      throw SignCommunicationServiceException(message, isUnavailable: true);
    }
  }

  @override
  Future<void> playSequence(
    List<SignToken> tokens, {
    Map<String, IslAnimationClip> pendingReviewClips = const {},
  }) async {
    if (_disposed) {
      return;
    }

    // Cancel any active sequence so multiple calls never overlap animations.
    final activeRun = ++_runId;
    _isDemoPoseActive = false;
    _activePendingDraftGlosses = pendingReviewClips.keys
        .map((k) => k.trim().toUpperCase())
        .toSet();
    _releasePauseGate();
    await _rendererAdapter.stop();

    if (_disposed || activeRun != _runId) {
      return;
    }

    if (tokens.isEmpty) {
      _emit(
        const SignAvatarPlaybackState(
          status: SignAvatarPlaybackStatus.completed,
          progress: 1.0,
        ),
      );
      return;
    }

    if (!_isPreloaded || !_rendererAdapter.isReady) {
      try {
        await preloadAssets();
      } catch (_) {
        // Error state already emitted by preloadAssets(); keep fallback safe.
        return;
      }
      if (_disposed || activeRun != _runId) {
        return;
      }
    }

    final defaultPose = _defaultPose;
    if (defaultPose != null) {
      await _rendererAdapter.resetToNeutral(defaultPose);
    }

    var playedClipCount = 0;
    var playedDraftCount = 0;
    var unsupportedCount = 0;

    for (var i = 0; i < tokens.length; i++) {
      await _waitIfPaused(activeRun);
      if (_disposed || activeRun != _runId) {
        return;
      }

      final token = tokens[i];
      final progress = (i + 1) / tokens.length;

      // Never silently skip unsupported words; allow explicit opt-in preview
      // clips strictly flagged as Pending Review drafts (never marked supported).
      final pendingDraftClip =
          pendingReviewClips[token.gloss.trim().toUpperCase()] ??
          pendingReviewClips[token.gloss];
      final assetPath = token.assetPath?.trim() ?? '';
      if ((!token.isSupported || assetPath.isEmpty) &&
          pendingDraftClip == null) {
        unsupportedCount++;
        _emit(
          SignAvatarPlaybackState(
            status: SignAvatarPlaybackStatus.unsupportedFallback,
            activeToken: token,
            progress: playedClipCount == 0
                ? 0.0
                : playedClipCount / tokens.length,
            activeIndex: i,
            totalTokens: tokens.length,
            errorMessage:
                'No licensed, validated ISL animation is available for "${token.gloss}". No gesture was performed on the avatar.',
          ),
        );
        if (unsupportedHoldDuration > Duration.zero) {
          final scaledMs =
              (unsupportedHoldDuration.inMilliseconds / _playbackSpeed)
                  .round()
                  .clamp(120, 4000);
          await Future<void>.delayed(Duration(milliseconds: scaledMs));
        }
        await _waitIfPaused(activeRun);
        if (_disposed || activeRun != _runId) {
          return;
        }
        continue;
      }

      try {
        final clip = pendingDraftClip ?? await _loadOrGetClip(assetPath);
        if (pendingDraftClip != null) {
          playedDraftCount++;
        }
        if (_disposed || activeRun != _runId) {
          return;
        }
        if (clip.stages.isEmpty || clip.stages.every((s) => s.isEmpty)) {
          _emit(
            SignAvatarPlaybackState(
              status: SignAvatarPlaybackStatus.error,
              activeToken: token,
              progress: playedClipCount == 0
                  ? 0.0
                  : playedClipCount / tokens.length,
              activeIndex: i,
              totalTokens: tokens.length,
              errorMessage:
                  'Animation clip "${clip.id}" contains no keyframes and cannot move the avatar.',
              isUnavailable: true,
            ),
          );
          return;
        }

        _emit(
          SignAvatarPlaybackState(
            status: SignAvatarPlaybackStatus.playing,
            activeToken: token,
            progress: progress,
            activeIndex: i,
            totalTokens: tokens.length,
          ),
        );

        await _rendererAdapter.playClip(clip, reduceMotion: reduceMotion);
        playedClipCount++;
        await _waitIfPaused(activeRun);
        if (_disposed || activeRun != _runId) {
          return;
        }

        if (defaultPose != null) {
          await _rendererAdapter.resetToNeutral(defaultPose);
        }
        if (i + 1 < tokens.length && interSignPause > Duration.zero) {
          final scaledMs = (interSignPause.inMilliseconds / _playbackSpeed)
              .round()
              .clamp(40, 2000);
          await Future<void>.delayed(Duration(milliseconds: scaledMs));
        }
      } on SignCommunicationServiceException catch (e) {
        if (_disposed || activeRun != _runId) {
          return;
        }
        _emit(
          SignAvatarPlaybackState(
            status: SignAvatarPlaybackStatus.error,
            activeToken: token,
            progress: progress,
            activeIndex: i,
            totalTokens: tokens.length,
            errorMessage: e.message,
            isUnavailable: e.isUnavailable,
          ),
        );
        return;
      } catch (e) {
        if (_disposed || activeRun != _runId) {
          return;
        }
        _emit(
          SignAvatarPlaybackState(
            status: SignAvatarPlaybackStatus.error,
            activeToken: token,
            progress: progress,
            activeIndex: i,
            totalTokens: tokens.length,
            errorMessage: 'Playback failed for "${token.gloss}": $e',
          ),
        );
        return;
      }
    }

    if (!_disposed && activeRun == _runId) {
      if (playedClipCount == 0 && unsupportedCount > 0) {
        _emit(
          SignAvatarPlaybackState(
            status: SignAvatarPlaybackStatus.unsupportedFallback,
            activeToken: tokens.last,
            progress: 0.0,
            activeIndex: tokens.length - 1,
            totalTokens: tokens.length,
            errorMessage:
                'No licensed, validated ISL animation was played for '
                '${tokens.map((t) => '"${t.gloss}"').join(', ')}. '
                'Showing text fallback only.',
            isUnavailable: true,
          ),
        );
      } else {
        _emit(
          SignAvatarPlaybackState(
            status: SignAvatarPlaybackStatus.completed,
            activeToken: tokens.last,
            progress: 1.0,
            activeIndex: tokens.length - 1,
            totalTokens: tokens.length,
            errorMessage: playedDraftCount > 0
                ? 'Previewed $playedDraftCount pending-review draft clip(s) '
                      '(Pending ISL Review – Not Validated)'
                      '${unsupportedCount > 0 ? '; $unsupportedCount word(s) had no clip and used text fallback.' : '.'}'
                : unsupportedCount > 0
                ? 'Played $playedClipCount animation clip(s); $unsupportedCount word(s) had no animation clip and used text fallback.'
                : null,
          ),
        );
      }
    }
  }

  /// Plays the original bent-arm + articulated-finger renderer demonstration
  /// pose through the exact same [SignAvatarRendererAdapter] pipeline.
  ///
  /// Explicitly marked `isSupported: true` only for renderer previewing — its
  /// gloss and source note disclose that it is **NOT a verified ISL sign**.
  Future<void> playTechnicalTestPose() async {
    if (_disposed) {
      return;
    }
    final activeRun = ++_runId;
    _isDemoPoseActive = true;
    _releasePauseGate();
    await _rendererAdapter.stop();
    if (_disposed || activeRun != _runId) {
      return;
    }
    if (!_isPreloaded || !_rendererAdapter.isReady) {
      try {
        await preloadAssets();
      } catch (_) {
        return;
      }
      if (_disposed || activeRun != _runId) {
        return;
      }
    }

    const demoToken = SignToken(
      gloss: 'TECHNICAL_TEST_POSE (Not ISL)',
      assetPath: null,
      durationMs: 3600,
      isSupported: true,
    );
    final defaultPose = _defaultPose;
    if (defaultPose != null) {
      await _rendererAdapter.resetToNeutral(defaultPose);
      if (_disposed || activeRun != _runId) {
        return;
      }
    }

    try {
      _emit(
        const SignAvatarPlaybackState(
          status: SignAvatarPlaybackStatus.playing,
          activeToken: demoToken,
          progress: 0.5,
          activeIndex: 0,
          totalTokens: 1,
        ),
      );
      await _rendererAdapter.playClip(
        HumanoidAvatarAssets.technicalTestPoseClip(),
        reduceMotion: reduceMotion,
      );
      await _waitIfPaused(activeRun);
      if (_disposed || activeRun != _runId) {
        return;
      }
      _isDemoPoseActive = false;
      _emit(
        const SignAvatarPlaybackState(
          status: SignAvatarPlaybackStatus.completed,
          activeToken: demoToken,
          progress: 1.0,
          activeIndex: 0,
          totalTokens: 1,
        ),
      );
    } on SignCommunicationServiceException catch (e) {
      if (_disposed || activeRun != _runId) {
        return;
      }
      _isDemoPoseActive = false;
      _emit(
        SignAvatarPlaybackState(
          status: SignAvatarPlaybackStatus.error,
          activeToken: demoToken,
          progress: 1.0,
          activeIndex: 0,
          totalTokens: 1,
          errorMessage: e.message,
          isUnavailable: e.isUnavailable,
        ),
      );
    } catch (e) {
      if (_disposed || activeRun != _runId) {
        return;
      }
      _isDemoPoseActive = false;
      _emit(
        SignAvatarPlaybackState(
          status: SignAvatarPlaybackStatus.error,
          activeToken: demoToken,
          progress: 1.0,
          activeIndex: 0,
          totalTokens: 1,
          errorMessage: 'Technical test pose failed: $e',
        ),
      );
    }
  }

  Future<IslAnimationClip> _loadOrGetClip(String assetPath) async {
    final cached = _clipCache[assetPath];
    if (cached != null) {
      return cached;
    }
    final loaded = await _animationLoader.loadClip(assetPath);
    _clipCache[assetPath] = loaded;
    return loaded;
  }

  @override
  Future<void> pause() async {
    if (_disposed) {
      return;
    }
    final current = _playbackState.value;
    if (current.status != SignAvatarPlaybackStatus.playing &&
        current.status != SignAvatarPlaybackStatus.unsupportedFallback) {
      return;
    }
    _isPaused = true;
    _pauseCompleter ??= Completer<void>();
    await _rendererAdapter.pause();
    _emit(current.copyWith(status: SignAvatarPlaybackStatus.paused));
  }

  @override
  Future<void> resume() async {
    if (_disposed || !_isPaused) {
      return;
    }
    final current = _playbackState.value;
    final token = current.activeToken;
    final hasClip =
        _isDemoPoseActive ||
        (token != null &&
            ((token.isSupported &&
                    (token.assetPath?.trim().isNotEmpty ?? false)) ||
                _activePendingDraftGlosses.contains(
                  token.gloss.trim().toUpperCase(),
                )));
    await _rendererAdapter.resume();
    _releasePauseGate();
    _emit(
      current.copyWith(
        status: hasClip
            ? SignAvatarPlaybackStatus.playing
            : SignAvatarPlaybackStatus.unsupportedFallback,
      ),
    );
  }

  @override
  Future<void> stop() async {
    _runId++;
    _isDemoPoseActive = false;
    _activePendingDraftGlosses = const {};
    _releasePauseGate();
    await _rendererAdapter.stop();
    final defaultPose = _defaultPose;
    if (defaultPose != null && _rendererAdapter.isReady) {
      await _rendererAdapter.resetToNeutral(defaultPose);
    }
    _emit(const SignAvatarPlaybackState.idle());
  }

  Future<void> syncPreferences({
    required bool highContrast,
    required bool reduceMotion,
  }) async {
    this.reduceMotion = reduceMotion;
    await _rendererAdapter.setHighContrast(highContrast);
    await _rendererAdapter.setReduceMotion(reduceMotion);
  }

  /// Adjusts animation playback speed (`0.25x` to `2.0x`) across both the
  /// Three.js renderer interpolator and inter-sign timing.
  Future<void> setPlaybackSpeed(double speed) async {
    final clamped = speed.clamp(0.25, 2.0).toDouble();
    _playbackSpeed = clamped;
    if (!_disposed) {
      await _rendererAdapter.setPlaybackSpeed(clamped);
    }
  }

  /// Sets the pause duration between consecutive sign clips (`0` to `1500 ms`).
  void setInterSignPauseMs(int pauseMs) {
    final clamped = pauseMs.clamp(0, 1500);
    interSignPause = Duration(milliseconds: clamped);
  }

  /// Switches the Three.js camera framing (`fullBody`, `upperBody`,
  /// `handsCloseup`) when supported by the active renderer adapter.
  Future<void> setCameraView(String mode) async {
    if (_disposed) {
      return;
    }
    final adapter = _rendererAdapter;
    if (adapter is WebViewAvatarRendererAdapter) {
      await adapter.setCameraView(mode);
    }
  }

  Future<void> _waitIfPaused(int activeRun) async {
    while (_isPaused && !_disposed && activeRun == _runId) {
      final gate = _pauseCompleter ??= Completer<void>();
      await gate.future;
    }
  }

  void _releasePauseGate() {
    _isPaused = false;
    final gate = _pauseCompleter;
    _pauseCompleter = null;
    if (gate != null && !gate.isCompleted) {
      gate.complete();
    }
  }

  void _emit(SignAvatarPlaybackState state) {
    if (!_disposed) {
      _playbackState.value = state;
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _runId++;
    _releasePauseGate();
    await _rendererAdapter.dispose();
    _clipCache.clear();
    _playbackState.dispose();
  }
}
