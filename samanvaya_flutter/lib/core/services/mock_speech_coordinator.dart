import 'dart:async';

import 'package:flutter/foundation.dart';

import 'speech_coordinator.dart';

/// In-memory [SpeechCoordinator] for mock mode, previews, and deterministic
/// unit/widget tests.
///
/// Mirrors the exact ownership, priority, preemption, cancellation, and
/// module-switch semantics of `FlutterTtsSpeechCoordinator`.
class MockSpeechCoordinator implements SpeechCoordinator {
  MockSpeechCoordinator({
    this.defaultLocale = 'en',
    this.manualCompletion = false,
    this.simulateUnavailable = false,
  }) : _notifier = ValueNotifier<SpeechPlaybackState>(
         SpeechPlaybackState.idle,
       );

  final String defaultLocale;

  /// When `true`, accepted `speak()` calls stay active until
  /// [completeActive] or a stop/preemption call finishes them.
  bool manualCompletion;

  /// When `true`, `speak()` degrades gracefully and returns
  /// [SpeechOutcome.unavailable].
  bool simulateUnavailable;

  final ValueNotifier<SpeechPlaybackState> _notifier;
  final List<SpeechRequest> spokenRequests = <SpeechRequest>[];
  final List<SpeechOwner> stoppedOwners = <SpeechOwner>[];
  int stopAllCount = 0;

  int _activeToken = 0;
  int _nextToken = 0;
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

    if (simulateUnavailable) {
      _setState(
        const SpeechPlaybackState(
          isSpeaking: false,
          lastError: 'TTS engine unavailable (simulated).',
        ),
      );
      return SpeechOutcome.unavailable;
    }

    if (_isBlockedByInactiveModule(request)) {
      return SpeechOutcome.skippedInactiveModule;
    }

    if (!_canAccept(request)) {
      return SpeechOutcome.skippedBusy;
    }

    _cancelActive();

    final locale = _resolveLocale(request.locale);
    final token = ++_nextToken;
    final completer = Completer<SpeechOutcome>();
    _activeToken = token;
    _activeOwner = request.owner;
    _activePriority = request.priority;
    _activeCompleter = completer;

    final normalized = SpeechRequest(
      owner: request.owner,
      text: trimmed,
      priority: request.priority,
      locale: locale,
      interrupt: request.interrupt,
      speechRate: request.speechRate,
      pitch: request.pitch,
    );
    spokenRequests.add(normalized);

    _setState(
      SpeechPlaybackState(
        isSpeaking: true,
        activeOwner: request.owner,
        activePriority: request.priority,
        activeLocale: locale,
        activeText: trimmed,
      ),
    );

    if (!manualCompletion) {
      scheduleMicrotask(() => _completeToken(token, SpeechOutcome.completed));
    }

    return completer.future;
  }

  /// Manually completes the currently active utterance when
  /// [manualCompletion] is enabled. Safe no-op if nothing is active.
  void completeActive([SpeechOutcome outcome = SpeechOutcome.completed]) {
    if (_activeToken == 0) return;
    _completeToken(_activeToken, outcome);
  }

  @override
  Future<void> stopForOwner(SpeechOwner owner) async {
    if (_disposed) return;
    stoppedOwners.add(owner);
    if (_activeOwner == owner) {
      _cancelActive();
    }
  }

  @override
  Future<void> stopAll() async {
    if (_disposed) return;
    stopAllCount++;
    _cancelActive();
  }

  @override
  Future<void> onActiveModuleChanged(SpeechOwner? activeOwner) async {
    if (_disposed) return;
    _hasActiveModuleRestriction = true;
    _currentModule = activeOwner;
    if (_activeOwner != null && _activeOwner != activeOwner) {
      _cancelActive();
    }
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
    // Automatic speech must never interrupt explicit speech.
    if (currentPriority == SpeechPriority.explicit) {
      return false;
    }
    return request.interrupt;
  }

  void _cancelActive() {
    if (_activeToken == 0) return;
    _completeToken(_activeToken, SpeechOutcome.cancelled);
  }

  void _completeToken(int token, SpeechOutcome outcome) {
    if (_disposed || token != _activeToken) {
      return;
    }
    final completer = _activeCompleter;
    _activeToken = 0;
    _activeOwner = null;
    _activePriority = null;
    _activeCompleter = null;
    _setState(SpeechPlaybackState.idle);
    if (completer != null && !completer.isCompleted) {
      completer.complete(outcome);
    }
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
    _activeOwner = null;
    _activePriority = null;
    _activeCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete(SpeechOutcome.cancelled);
    }
    _notifier.dispose();
  }
}
