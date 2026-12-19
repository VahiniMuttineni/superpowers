import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../../core/services/speech_coordinator.dart';

/// Lifecycle states exposed by [AacSpeechService].
enum AacSpeechStatus { idle, speaking, unavailable, error }

/// Feature-local AAC speech output contract for Member 4.
///
/// Explicit user taps to speak an AAC phrase must always run regardless of
/// `PreferencesService.audioAlertsEnabled`.
abstract interface class AacSpeechService {
  ValueListenable<AacSpeechStatus> get status;

  /// Explicitly speaks [text] using optional BCP-47 [locale].
  Future<void> speak(String text, {String? locale});

  /// Immediately stops any active speech output.
  Future<void> stop();

  /// Stops speech owned by AAC and releases local listeners (never disposes
  /// the shared [SpeechCoordinator]).
  void dispose();
}

/// Integrated [AacSpeechService] delegating exclusively to Member 1's shared
/// [SpeechCoordinator] under [SpeechOwner.aacCommunication] with
/// [SpeechPriority.explicit].
///
/// - Never creates its own `FlutterTts` engine.
/// - Never gates explicit AAC speech on `audioAlertsEnabled`.
/// - Never disposes the shared [SpeechCoordinator].
class CoordinatorAacSpeechService implements AacSpeechService {
  CoordinatorAacSpeechService({required this._coordinator}) {
    _coordinator?.state.addListener(_onCoordinatorStateChanged);
    _syncStatusFromCoordinator();
  }

  final SpeechCoordinator? _coordinator;
  final ValueNotifier<AacSpeechStatus> _status = ValueNotifier<AacSpeechStatus>(
    AacSpeechStatus.idle,
  );
  SpeechOutcome? _lastOutcome;
  bool _disposed = false;

  /// Outcome returned by the most recent [speak] call, if any.
  SpeechOutcome? get lastOutcome => _lastOutcome;

  @override
  ValueListenable<AacSpeechStatus> get status => _status;

  @override
  Future<void> speak(String text, {String? locale}) async {
    if (_disposed) {
      return;
    }

    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      _lastOutcome = SpeechOutcome.skippedEmpty;
      return;
    }

    final coordinator = _coordinator;
    if (coordinator == null) {
      _lastOutcome = SpeechOutcome.unavailable;
      _setStatus(AacSpeechStatus.unavailable);
      return;
    }

    _lastOutcome = null;
    final outcome = await coordinator.speak(
      SpeechRequest(
        owner: SpeechOwner.aacCommunication,
        text: trimmed,
        priority: SpeechPriority.explicit,
        locale: locale,
      ),
    );

    if (_disposed) {
      return;
    }

    _lastOutcome = outcome;
    switch (outcome) {
      case SpeechOutcome.unavailable:
        _setStatus(AacSpeechStatus.unavailable);
      case SpeechOutcome.completed:
      case SpeechOutcome.cancelled:
      case SpeechOutcome.skippedBusy:
      case SpeechOutcome.skippedInactiveModule:
      case SpeechOutcome.skippedEmpty:
        if (!coordinator.state.value.isSpeaking ||
            coordinator.state.value.activeOwner !=
                SpeechOwner.aacCommunication) {
          _setStatus(AacSpeechStatus.idle);
        }
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed) {
      return;
    }
    await _coordinator?.stopForOwner(SpeechOwner.aacCommunication);
    if (!_disposed && _status.value == AacSpeechStatus.speaking) {
      _setStatus(AacSpeechStatus.idle);
    }
  }

  void _onCoordinatorStateChanged() {
    if (_disposed) {
      return;
    }
    _syncStatusFromCoordinator();
  }

  void _syncStatusFromCoordinator() {
    final coordinator = _coordinator;
    if (coordinator == null) {
      _setStatus(AacSpeechStatus.unavailable);
      return;
    }

    final playback = coordinator.state.value;
    if (playback.isSpeaking &&
        playback.activeOwner == SpeechOwner.aacCommunication) {
      _setStatus(AacSpeechStatus.speaking);
      return;
    }

    if (_status.value == AacSpeechStatus.speaking) {
      _setStatus(AacSpeechStatus.idle);
    }
  }

  void _setStatus(AacSpeechStatus next) {
    if (!_disposed && _status.value != next) {
      _status.value = next;
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    final coordinator = _coordinator;
    coordinator?.state.removeListener(_onCoordinatorStateChanged);
    if (coordinator != null) {
      unawaited(coordinator.stopForOwner(SpeechOwner.aacCommunication));
    }
    _status.dispose();
  }
}

/// Legacy standalone `flutter_tts`-backed implementation retained only for
/// isolated legacy tests.
///
/// Integrated playback must use [CoordinatorAacSpeechService] backed by
/// `AppDependencies.speechCoordinator`.
@Deprecated(
  'Use CoordinatorAacSpeechService with AppDependencies.speechCoordinator.',
)
class FlutterTtsAacSpeechService implements AacSpeechService {
  FlutterTtsAacSpeechService({FlutterTts? tts}) : _tts = tts ?? FlutterTts() {
    _configureHandlers();
  }

  final FlutterTts _tts;
  final ValueNotifier<AacSpeechStatus> _status = ValueNotifier<AacSpeechStatus>(
    AacSpeechStatus.idle,
  );
  bool _disposed = false;
  bool _initialized = false;

  @override
  ValueListenable<AacSpeechStatus> get status => _status;

  void _configureHandlers() {
    if (_initialized) {
      return;
    }
    _initialized = true;
    try {
      _tts.setStartHandler(() {
        _setStatus(AacSpeechStatus.speaking);
      });
      _tts.setCompletionHandler(() {
        _setStatus(AacSpeechStatus.idle);
      });
      _tts.setCancelHandler(() {
        _setStatus(AacSpeechStatus.idle);
      });
      _tts.setErrorHandler((_) {
        _setStatus(AacSpeechStatus.error);
      });
    } on MissingPluginException {
      _setStatus(AacSpeechStatus.unavailable);
    } on PlatformException {
      _setStatus(AacSpeechStatus.unavailable);
    } catch (_) {
      _setStatus(AacSpeechStatus.unavailable);
    }
  }

  @override
  Future<void> speak(String text, {String? locale}) async {
    if (_disposed) {
      return;
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }

    try {
      final resolvedLocale = (locale == null || locale.trim().isEmpty)
          ? 'en'
          : locale.trim();
      await _tts.stop();
      await _tts.setLanguage(resolvedLocale);
      _setStatus(AacSpeechStatus.speaking);
      final result = await _tts.speak(trimmed);
      if (result == 0) {
        _setStatus(AacSpeechStatus.error);
      }
    } on MissingPluginException {
      _setStatus(AacSpeechStatus.unavailable);
    } on PlatformException {
      _setStatus(AacSpeechStatus.error);
    } catch (_) {
      _setStatus(AacSpeechStatus.error);
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed) {
      return;
    }
    try {
      await _tts.stop();
      if (_status.value == AacSpeechStatus.speaking) {
        _setStatus(AacSpeechStatus.idle);
      }
    } on MissingPluginException {
      _setStatus(AacSpeechStatus.unavailable);
    } on PlatformException {
      _setStatus(AacSpeechStatus.error);
    } catch (_) {
      _setStatus(AacSpeechStatus.error);
    }
  }

  void _setStatus(AacSpeechStatus next) {
    if (!_disposed && _status.value != next) {
      _status.value = next;
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    try {
      _tts.stop();
    } catch (_) {
      // Ignore shutdown failures when platform plugin is absent.
    }
    _status.dispose();
  }
}

/// In-memory mock implementation of [AacSpeechService] for tests and demos.
class MockAacSpeechService implements AacSpeechService {
  MockAacSpeechService({
    this.simulateUnavailable = false,
    this.simulateError = false,
    this.autoComplete = true,
  });

  bool simulateUnavailable;
  bool simulateError;
  bool autoComplete;

  final List<String> spokenTexts = <String>[];
  final List<String?> spokenLocales = <String?>[];
  int stopCallCount = 0;

  final ValueNotifier<AacSpeechStatus> _status = ValueNotifier<AacSpeechStatus>(
    AacSpeechStatus.idle,
  );
  bool _disposed = false;

  @override
  ValueListenable<AacSpeechStatus> get status => _status;

  @override
  Future<void> speak(String text, {String? locale}) async {
    if (_disposed) {
      return;
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    if (simulateUnavailable) {
      _status.value = AacSpeechStatus.unavailable;
      return;
    }
    if (simulateError) {
      _status.value = AacSpeechStatus.error;
      return;
    }

    spokenTexts.add(trimmed);
    spokenLocales.add(locale);
    _status.value = AacSpeechStatus.speaking;

    if (autoComplete && !_disposed) {
      _status.value = AacSpeechStatus.idle;
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed) {
      return;
    }
    stopCallCount++;
    if (_status.value == AacSpeechStatus.speaking) {
      _status.value = AacSpeechStatus.idle;
    }
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _status.dispose();
  }
}
