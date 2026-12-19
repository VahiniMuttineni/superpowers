import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'speech_coordinator.dart';

/// Thin adapter over [FlutterTts] so [FlutterTtsSpeechCoordinator] can be
/// unit-tested deterministically without platform channels.
abstract interface class TtsEngineAdapter {
  void setStartHandler(VoidCallback handler);
  void setCompletionHandler(VoidCallback handler);
  void setCancelHandler(VoidCallback handler);
  void setErrorHandler(void Function(Object? message) handler);
  Future<void> awaitSpeakCompletion(bool awaitCompletion);
  Future<void> setLanguage(String locale);
  Future<void> setSpeechRate(double rate);
  Future<void> setPitch(double pitch);
  Future<dynamic> speak(String text);
  Future<void> stop();
}

/// Production [TtsEngineAdapter] backed by a single shared [FlutterTts]
/// instance.
class FlutterTtsEngineAdapter implements TtsEngineAdapter {
  FlutterTtsEngineAdapter([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  @override
  void setStartHandler(VoidCallback handler) => _tts.setStartHandler(handler);

  @override
  void setCompletionHandler(VoidCallback handler) =>
      _tts.setCompletionHandler(handler);

  @override
  void setCancelHandler(VoidCallback handler) => _tts.setCancelHandler(handler);

  @override
  void setErrorHandler(void Function(Object? message) handler) =>
      _tts.setErrorHandler(handler);

  @override
  Future<void> awaitSpeakCompletion(bool awaitCompletion) async {
    await _tts.awaitSpeakCompletion(awaitCompletion);
  }

  @override
  Future<void> setLanguage(String locale) async {
    await _tts.setLanguage(locale);
  }

  @override
  Future<void> setSpeechRate(double rate) async {
    await _tts.setSpeechRate(rate);
  }

  @override
  Future<void> setPitch(double pitch) async {
    await _tts.setPitch(pitch);
  }

  @override
  Future<dynamic> speak(String text) => _tts.speak(text);

  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}

/// Shared [SpeechCoordinator] backed by a single lazily initialized
/// [TtsEngineAdapter] (`flutter_tts`).
///
/// Guarantees:
/// - **Single shared TTS engine** serialized via an internal async queue.
/// - **Priority enforcement:** [SpeechPriority.explicit] preempts
///   [SpeechPriority.automatic] and earlier explicit speech; automatic
///   announcements never interrupt explicit speech.
/// - **Module-switch gating:** once [onActiveModuleChanged] is called, delayed
///   [SpeechPriority.automatic] announcements from inactive modules return
///   [SpeechOutcome.skippedInactiveModule] so background timers cannot restart
///   speech after navigation.
/// - **Stale callback immunity (with honest plugin limitation):** every
///   utterance receives a monotonic token cleared before `stop()` so late
///   completion/cancel/error callbacks fired during preemption, stopping,
///   setup, or disposal cannot affect newer playback. However,
///   `flutter_tts 4.2.5` callbacks (`speak.onComplete`, `speak.onCancel`,
///   `speak.onError`) carry **no utterance ID**, so a severely delayed native
///   callback arriving *after* a replacement `engine.speak()` has already
///   started cannot be distinguished from the replacement utterance in Dart.
/// - **Ephemeral privacy:** active speech text is held only in memory while
///   speaking and is never persisted or logged.
/// - **Non-blocking channel usage:** keeps `awaitSpeakCompletion(false)` so
///   queued `stop()` calls cannot deadlock behind a long utterance.
/// - **Graceful failures:** platform/plugin errors transition state cleanly to
///   idle with `lastError` and return [SpeechOutcome.unavailable].
class FlutterTtsSpeechCoordinator implements SpeechCoordinator {
  FlutterTtsSpeechCoordinator({
    TtsEngineAdapter? engine,
    this.defaultLocale = 'en',
  }) : _notifier = ValueNotifier<SpeechPlaybackState>(
         SpeechPlaybackState.idle,
       ),
       // ignore: prefer_initializing_formals
       _engine = engine;

  final String defaultLocale;
  final ValueNotifier<SpeechPlaybackState> _notifier;

  TtsEngineAdapter? _engine;
  bool _engineInitialized = false;
  String? _lastLocale;
  double? _lastSpeechRate;
  double? _lastPitch;

  Future<void> _opChain = Future<void>.value();
  int _nextToken = 0;
  int _activeToken = 0;
  int? _engineUtteranceToken;
  SpeechOwner? _activeOwner;
  SpeechPriority? _activePriority;
  SpeechOwner? _currentModule;
  bool _hasActiveModuleRestriction = false;
  Completer<SpeechOutcome>? _activeCompleter;
  bool _disposed = false;

  @override
  ValueListenable<SpeechPlaybackState> get state => _notifier;

  @override
  Future<SpeechOutcome> speak(SpeechRequest request) async {
    if (_disposed) {
      return SpeechOutcome.cancelled;
    }

    final trimmed = request.text.trim();
    if (trimmed.isEmpty) {
      return SpeechOutcome.skippedEmpty;
    }

    if (_isBlockedByInactiveModule(request)) {
      return SpeechOutcome.skippedInactiveModule;
    }

    if (!_canAccept(request)) {
      return SpeechOutcome.skippedBusy;
    }

    final hadActivePlayback = _activeToken != 0;
    final token = ++_nextToken;
    final completer = Completer<SpeechOutcome>();

    // Cancel any active utterance synchronously before queuing stop/speak so
    // late callbacks from the prior utterance are ignored immediately.
    if (hadActivePlayback) {
      _completeActive(
        SpeechOutcome.cancelled,
        nextState: SpeechPlaybackState.idle,
      );
    }

    final locale = _resolveLocale(request.locale);
    _activeToken = token;
    _activeOwner = request.owner;
    _activePriority = request.priority;
    _activeCompleter = completer;

    _setState(
      SpeechPlaybackState(
        isSpeaking: true,
        activeOwner: request.owner,
        activePriority: request.priority,
        activeLocale: locale,
        activeText: trimmed,
      ),
    );

    unawaited(
      _enqueue(() async {
        if (_disposed || _activeToken != token) {
          return;
        }

        final engine = _ensureEngine();
        if (engine == null) {
          _failToken(token, 'TTS engine could not be initialized.');
          return;
        }

        if (!_engineInitialized) {
          try {
            await engine.awaitSpeakCompletion(false);
            _engineInitialized = true;
          } catch (_) {
            // Continue even if platform ignores awaitSpeakCompletion.
            _engineInitialized = true;
          }
        }

        if (_disposed || _activeToken != token) {
          return;
        }

        if (hadActivePlayback) {
          try {
            _engineUtteranceToken = null;
            await engine.stop();
          } catch (_) {
            // Best-effort stop before starting the preempting utterance.
          }
        }

        if (_disposed || _activeToken != token) {
          return;
        }

        String? localeWarning;
        if (_lastLocale != locale) {
          try {
            await engine.setLanguage(locale);
            _lastLocale = locale;
          } catch (error) {
            localeWarning = 'Locale "$locale" unavailable: $error';
          }
        }

        if (_disposed || _activeToken != token) {
          return;
        }

        final rate = request.speechRate;
        if (rate != null) {
          final clampedRate = rate.clamp(0.0, 1.0);
          if (_lastSpeechRate != clampedRate) {
            try {
              await engine.setSpeechRate(clampedRate);
              _lastSpeechRate = clampedRate;
            } catch (_) {
              // Ignore optional rate override failures.
            }
          }
        }

        final pitch = request.pitch;
        if (pitch != null) {
          final clampedPitch = pitch.clamp(0.5, 2.0);
          if (_lastPitch != clampedPitch) {
            try {
              await engine.setPitch(clampedPitch);
              _lastPitch = clampedPitch;
            } catch (_) {
              // Ignore optional pitch override failures.
            }
          }
        }

        if (_disposed || _activeToken != token) {
          return;
        }

        if (localeWarning != null) {
          _setState(
            SpeechPlaybackState(
              isSpeaking: true,
              activeOwner: request.owner,
              activePriority: request.priority,
              activeLocale: locale,
              activeText: trimmed,
              lastError: localeWarning,
            ),
          );
        }

        try {
          _engineUtteranceToken = token;
          final result = await engine.speak(trimmed);
          if (result == 0) {
            _failToken(token, 'TTS engine declined playback.');
          }
        } catch (error) {
          _failToken(token, 'TTS playback failed: $error');
        }
      }),
    );

    return completer.future;
  }

  @override
  Future<void> stopForOwner(SpeechOwner owner) async {
    if (_disposed) return;
    if (_activeOwner != owner) {
      return;
    }
    await _cancelAndStopEngine();
  }

  @override
  Future<void> stopAll() async {
    if (_disposed) return;
    await _cancelAndStopEngine();
  }

  @override
  Future<void> onActiveModuleChanged(SpeechOwner? activeOwner) async {
    if (_disposed) return;
    _hasActiveModuleRestriction = true;
    _currentModule = activeOwner;
    if (_activeOwner == null || _activeOwner == activeOwner) {
      return;
    }
    await _cancelAndStopEngine();
  }

  bool _isBlockedByInactiveModule(SpeechRequest request) {
    if (!_hasActiveModuleRestriction) return false;
    if (request.priority == SpeechPriority.explicit) return false;
    if (request.owner == SpeechOwner.system) return false;
    return request.owner != _currentModule;
  }

  bool _canAccept(SpeechRequest request) {
    final currentPriority = _activePriority;
    if (currentPriority == null) {
      return true;
    }
    if (request.priority == SpeechPriority.explicit) {
      return true;
    }
    // Automatic announcements never interrupt explicit user speech.
    if (currentPriority == SpeechPriority.explicit) {
      return false;
    }
    return request.interrupt;
  }

  TtsEngineAdapter? _ensureEngine() {
    if (_engine != null) {
      if (!_handlersAttached) {
        _attachHandlers(_engine!);
      }
      return _engine;
    }
    try {
      final created = FlutterTtsEngineAdapter();
      _engine = created;
      _attachHandlers(created);
      return created;
    } catch (_) {
      return null;
    }
  }

  bool _handlersAttached = false;

  void _attachHandlers(TtsEngineAdapter engine) {
    if (_handlersAttached) return;
    _handlersAttached = true;

    engine.setStartHandler(() {
      if (_disposed) return;
      final token = _engineUtteranceToken;
      if (token == null || token != _activeToken) return;
      final current = _notifier.value;
      if (!current.isSpeaking) {
        _setState(
          SpeechPlaybackState(
            isSpeaking: true,
            activeOwner: current.activeOwner,
            activePriority: current.activePriority,
            activeLocale: current.activeLocale,
            activeText: current.activeText,
            lastError: current.lastError,
          ),
        );
      }
    });

    engine.setCompletionHandler(() {
      final token = _engineUtteranceToken;
      if (_disposed || token == null || token != _activeToken) return;
      _completeActive(
        SpeechOutcome.completed,
        nextState: SpeechPlaybackState.idle,
      );
    });

    engine.setCancelHandler(() {
      final token = _engineUtteranceToken;
      if (_disposed || token == null || token != _activeToken) return;
      _completeActive(
        SpeechOutcome.cancelled,
        nextState: SpeechPlaybackState.idle,
      );
    });

    engine.setErrorHandler((message) {
      final token = _engineUtteranceToken;
      if (_disposed || token == null || token != _activeToken) return;
      _failToken(
        token,
        message == null ? 'TTS playback error.' : 'TTS error: $message',
      );
    });
  }

  Future<void> _cancelAndStopEngine() {
    _engineUtteranceToken = null;
    _completeActive(
      SpeechOutcome.cancelled,
      nextState: SpeechPlaybackState.idle,
    );
    return _enqueue(() async {
      final engine = _engine;
      if (engine == null) return;
      try {
        await engine.stop();
      } catch (_) {
        // Ignore platform errors while stopping.
      }
    });
  }

  void _failToken(int token, String errorMessage) {
    if (_disposed || token != _activeToken) {
      return;
    }
    _completeActive(
      SpeechOutcome.unavailable,
      nextState: SpeechPlaybackState(
        isSpeaking: false,
        lastError: errorMessage,
      ),
    );
  }

  void _completeActive(
    SpeechOutcome outcome, {
    required SpeechPlaybackState nextState,
  }) {
    final completer = _activeCompleter;
    _activeToken = 0;
    _engineUtteranceToken = null;
    _activeOwner = null;
    _activePriority = null;
    _activeCompleter = null;
    _setState(nextState);
    if (completer != null && !completer.isCompleted) {
      completer.complete(outcome);
    }
  }

  Future<void> _enqueue(Future<void> Function() action) {
    final next = _opChain.then((_) => action());
    _opChain = next.catchError((_) {});
    return next;
  }

  String _resolveLocale(String? locale) {
    final trimmed = locale?.trim();
    return (trimmed == null || trimmed.isEmpty) ? defaultLocale : trimmed;
  }

  void _setState(SpeechPlaybackState next) {
    if (!_disposed) {
      _notifier.value = next;
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final completer = _activeCompleter;
    _activeToken = 0;
    _engineUtteranceToken = null;
    _activeOwner = null;
    _activePriority = null;
    _activeCompleter = null;

    final engine = _engine;
    if (engine != null && _handlersAttached) {
      engine.setStartHandler(() {});
      engine.setCompletionHandler(() {});
      engine.setCancelHandler(() {});
      engine.setErrorHandler((_) {});
      unawaited(
        _enqueue(() async {
          try {
            await engine.stop();
          } catch (_) {
            // Best-effort cleanup on dispose.
          }
        }),
      );
    }

    if (completer != null && !completer.isCompleted) {
      completer.complete(SpeechOutcome.cancelled);
    }
    _notifier.dispose();
  }
}
