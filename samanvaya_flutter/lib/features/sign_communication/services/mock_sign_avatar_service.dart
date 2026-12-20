import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/sign_avatar_playback_state.dart';
import '../models/sign_token.dart';
import 'isl_vocabulary.dart';
import 'sign_avatar_service.dart';
import 'sign_communication_exceptions.dart';

/// Deterministic mock implementation of [SignAvatarService] simulating ISL
/// avatar playback, pause/resume/stop, and unsupported-sign fallback states.
class MockSignAvatarService implements SignAvatarService {
  MockSignAvatarService({
    this.stepDurationOverride,
    this.preloadDelay = Duration.zero,
    this.simulateLoadError = false,
    this.reduceMotion = false,
  });

  /// Overrides per-token wait duration for fast deterministic tests.
  final Duration? stepDurationOverride;
  final Duration preloadDelay;
  final bool simulateLoadError;
  bool reduceMotion;

  final ValueNotifier<SignAvatarPlaybackState> _playbackState =
      ValueNotifier<SignAvatarPlaybackState>(
        const SignAvatarPlaybackState.idle(),
      );

  int _runId = 0;
  bool _isPaused = false;
  double _playbackSpeed = 1.0;
  Completer<void>? _pauseCompleter;
  bool _disposed = false;

  double get playbackSpeed => _playbackSpeed;

  Future<void> setPlaybackSpeed(double speed) async {
    _playbackSpeed = speed.clamp(0.25, 2.0).toDouble();
  }

  @override
  List<String> get supportedVocabulary => IslVocabulary.glosses;

  @override
  ValueListenable<SignAvatarPlaybackState> get playbackState => _playbackState;

  @override
  Future<void> preloadAssets() async {
    if (_disposed) {
      return;
    }
    _emit(
      const SignAvatarPlaybackState(status: SignAvatarPlaybackStatus.loading),
    );
    if (preloadDelay > Duration.zero) {
      await Future<void>.delayed(preloadDelay);
    }
    if (_disposed) {
      return;
    }
    if (simulateLoadError) {
      _emit(
        const SignAvatarPlaybackState(
          status: SignAvatarPlaybackStatus.error,
          errorMessage: 'Unable to load 3D ISL avatar model.',
        ),
      );
      throw const SignCommunicationServiceException(
        'Unable to load 3D ISL avatar model.',
      );
    }
    _emit(const SignAvatarPlaybackState.idle());
  }

  @override
  Future<void> playSequence(List<SignToken> tokens) async {
    if (_disposed) {
      return;
    }
    _runId++;
    final activeRun = _runId;
    _releasePauseGate();

    if (tokens.isEmpty) {
      _emit(
        const SignAvatarPlaybackState(
          status: SignAvatarPlaybackStatus.completed,
          progress: 1.0,
        ),
      );
      return;
    }

    var playedCount = 0;
    var unsupportedCount = 0;

    for (var i = 0; i < tokens.length; i++) {
      await _waitIfPaused(activeRun);
      if (_disposed || activeRun != _runId) {
        return;
      }

      final token = tokens[i];
      final hasAnimation =
          token.isSupported &&
          token.assetPath != null &&
          token.assetPath!.trim().isNotEmpty &&
          supportedVocabulary.contains(token.gloss);

      if (hasAnimation) {
        playedCount++;
      } else {
        unsupportedCount++;
      }

      final progress = hasAnimation
          ? (i + 1) / tokens.length
          : (playedCount / tokens.length);
      _emit(
        SignAvatarPlaybackState(
          status: hasAnimation
              ? SignAvatarPlaybackStatus.playing
              : SignAvatarPlaybackStatus.unsupportedFallback,
          activeToken: token,
          progress: progress,
          activeIndex: i,
          totalTokens: tokens.length,
          errorMessage: hasAnimation
              ? null
              : 'No licensed, validated ISL animation is available for "${token.gloss}". No gesture was performed.',
        ),
      );

      final delay = _resolveTokenDuration(token);
      if (delay > Duration.zero) {
        await Future<void>.delayed(delay);
      }
      await _waitIfPaused(activeRun);
      if (_disposed || activeRun != _runId) {
        return;
      }
    }

    if (!_disposed && activeRun == _runId) {
      if (playedCount == 0 && unsupportedCount > 0) {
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
          ),
        );
      }
    }
  }

  Duration _resolveTokenDuration(SignToken token) {
    if (stepDurationOverride != null) {
      return stepDurationOverride!;
    }
    final baseMs = token.durationMs > 0 ? token.durationMs : 1200;
    // Slightly gentler step cadence when reduceMotion is active.
    final motionAdjusted = reduceMotion ? baseMs * 1.25 : baseMs.toDouble();
    final effectiveMs = (motionAdjusted / _playbackSpeed).round();
    return Duration(milliseconds: effectiveMs);
  }

  Future<void> _waitIfPaused(int activeRun) async {
    while (_isPaused && !_disposed && activeRun == _runId) {
      final gate = _pauseCompleter ??= Completer<void>();
      await gate.future;
    }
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
    _emit(current.copyWith(status: SignAvatarPlaybackStatus.paused));
  }

  @override
  Future<void> resume() async {
    if (_disposed || !_isPaused) {
      return;
    }
    final current = _playbackState.value;
    final token = current.activeToken;
    final isSupported =
        token != null &&
        token.isSupported &&
        token.assetPath != null &&
        supportedVocabulary.contains(token.gloss);
    _releasePauseGate();
    _emit(
      current.copyWith(
        status: isSupported
            ? SignAvatarPlaybackStatus.playing
            : SignAvatarPlaybackStatus.unsupportedFallback,
      ),
    );
  }

  @override
  Future<void> stop() async {
    _runId++;
    _releasePauseGate();
    _emit(const SignAvatarPlaybackState.idle());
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
    _disposed = true;
    _runId++;
    _releasePauseGate();
    _playbackState.dispose();
  }
}
