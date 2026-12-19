import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/speech_coordinator.dart';
import '../models/feature_view_status.dart';
import 'communication_tts_service.dart';
import 'sign_communication_exceptions.dart';

/// Adapter connecting Member 3's [CommunicationTtsService] contract to the
/// shared single-engine [SpeechCoordinator] under [SpeechOwner.signCommunication].
///
/// Respects cross-module ownership, explicit priority preemption, locale tags,
/// skipped/cancelled/unavailable outcomes, and safe per-owner stopping without
/// disposing the shared coordinator itself.
class CoordinatedCommunicationTtsService implements CommunicationTtsService {
  CoordinatedCommunicationTtsService({
    required this._speechCoordinator,
    this.defaultLocale = 'en',
    this.defaultPriority = SpeechPriority.explicit,
  });

  SpeechCoordinator _speechCoordinator;
  final String defaultLocale;
  final SpeechPriority defaultPriority;
  SpeechOutcome? _lastOutcome;
  bool _disposed = false;

  /// Active shared [SpeechCoordinator].
  SpeechCoordinator get speechCoordinator => _speechCoordinator;

  /// Replaces the bound coordinator cleanly when an inherited scope updates.
  void updateCoordinator(SpeechCoordinator nextCoordinator) {
    if (_disposed || identical(_speechCoordinator, nextCoordinator)) {
      return;
    }
    unawaited(_speechCoordinator.stopForOwner(SpeechOwner.signCommunication));
    _speechCoordinator = nextCoordinator;
  }

  /// Most recent [SpeechOutcome] returned by [SpeechCoordinator.speak].
  SpeechOutcome? get lastOutcome => _lastOutcome;

  /// Observable playback state from the shared [SpeechCoordinator].
  ValueListenable<SpeechPlaybackState> get coordinatorState =>
      _speechCoordinator.state;

  /// Whether [SpeechOwner.signCommunication] currently owns active TTS output.
  bool get isSpeakingOwned {
    final current = _speechCoordinator.state.value;
    return current.isSpeaking &&
        current.activeOwner == SpeechOwner.signCommunication;
  }

  @override
  Future<void> speak(
    String text, {
    String? locale,
    SpeechPriority? priority,
  }) async {
    if (_disposed) {
      return;
    }
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      _lastOutcome = SpeechOutcome.skippedEmpty;
      return;
    }

    final resolvedLocale = (locale != null && locale.trim().isNotEmpty)
        ? locale.trim()
        : defaultLocale;

    final outcome = await _speechCoordinator.speak(
      SpeechRequest(
        owner: SpeechOwner.signCommunication,
        text: trimmed,
        priority: priority ?? defaultPriority,
        locale: resolvedLocale,
      ),
    );
    _lastOutcome = outcome;

    if (outcome == SpeechOutcome.unavailable) {
      final coordinatorError = _speechCoordinator.state.value.lastError;
      throw SignCommunicationServiceException(
        coordinatorError != null && coordinatorError.trim().isNotEmpty
            ? coordinatorError
            : 'Text-to-speech engine is unavailable on this device.',
        isUnavailable: true,
      );
    }
  }

  /// Maps non-error [SpeechOutcome] outcomes (`skippedBusy`,
  /// `skippedInactiveModule`, `cancelled`) to an informative UI status banner,
  /// or returns `null` when speech completed cleanly.
  SignFeatureStateInfo? statusInfoForLastOutcome() {
    return switch (_lastOutcome) {
      SpeechOutcome.skippedBusy => const SignFeatureStateInfo.success(
        'Audio skipped while higher-priority speech is active.',
      ),
      SpeechOutcome.skippedInactiveModule => const SignFeatureStateInfo.success(
        'Audio skipped while Sign Communication is inactive.',
      ),
      SpeechOutcome.cancelled => const SignFeatureStateInfo.success(
        'Audio playback stopped.',
      ),
      _ => null,
    };
  }

  @override
  Future<void> stop() async {
    await _speechCoordinator.stopForOwner(SpeechOwner.signCommunication);
  }

  /// Releases Member 3 ownership of any active utterance without disposing the
  /// shared [SpeechCoordinator] owned by `AppDependencies`.
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    unawaited(_speechCoordinator.stopForOwner(SpeechOwner.signCommunication));
  }
}

/// Maps coordinated non-throwing TTS outcomes across Member 3 controllers.
SignFeatureStateInfo? coordinatedSpeechStatusInfo(
  CommunicationTtsService ttsService,
) {
  if (ttsService is CoordinatedCommunicationTtsService) {
    return ttsService.statusInfoForLastOutcome();
  }
  return null;
}
