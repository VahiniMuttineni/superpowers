import 'package:flutter/foundation.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';

import 'announcement_service.dart';

/// Feature-owned [AnnouncementService] adapter delegating all Blind & Visual
/// Assistance speech playback to Samanvaya's single shared [SpeechCoordinator].
///
/// Rules enforced:
/// - Always tags requests with [SpeechOwner.blindAssistance].
/// - Never instantiates a separate `FlutterTts` engine.
/// - Never disposes the shared [coordinator] (owned by `AppDependencies`).
/// - Calls `stopForOwner(SpeechOwner.blindAssistance)` when stopping/exiting.
class CoordinatedAnnouncementService implements AnnouncementService {
  CoordinatedAnnouncementService({
    required this.coordinator,
    this.owner = SpeechOwner.blindAssistance,
  });

  final SpeechCoordinator coordinator;
  final SpeechOwner owner;

  final ValueNotifier<SpeechOutcome?> _lastOutcome = ValueNotifier(null);

  /// Observable terminal outcome of the most recent speech request.
  ValueListenable<SpeechOutcome?> get lastOutcome => _lastOutcome;

  @override
  bool get isSimulated => coordinator is MockSpeechCoordinator;

  /// Submits [text] to the shared [SpeechCoordinator] with an explicit
  /// [SpeechPriority] (`automatic` for background alerts, `explicit` for direct
  /// user actions like OCR "Read Aloud" or "Repeat Alert").
  Future<SpeechOutcome> speakWithPriority(
    String text, {
    required SpeechPriority priority,
    bool interrupt = false,
    String? locale,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      _lastOutcome.value = SpeechOutcome.skippedEmpty;
      return SpeechOutcome.skippedEmpty;
    }

    try {
      final outcome = await coordinator.speak(
        SpeechRequest(
          owner: owner,
          text: trimmed,
          priority: priority,
          interrupt: interrupt,
          locale: locale,
        ),
      );
      _lastOutcome.value = outcome;
      return outcome;
    } catch (_) {
      _lastOutcome.value = SpeechOutcome.unavailable;
      return SpeechOutcome.unavailable;
    }
  }

  /// Default [AnnouncementService.speak] routes to [SpeechPriority.automatic]
  /// so callers that do not specify priority never accidentally preempt explicit
  /// user speech (e.g., AAC quick phrases or typed sign communication).
  @override
  Future<void> speak(
    String text, {
    bool interrupt = false,
    String? locale,
  }) async {
    await speakWithPriority(
      text,
      priority: SpeechPriority.automatic,
      interrupt: interrupt,
      locale: locale,
    );
  }

  @override
  Future<void> stop() async {
    try {
      await coordinator.stopForOwner(owner);
    } catch (_) {
      // Safe no-op if coordinator is already shutting down.
    }
  }

  /// Releases only this adapter's local notifier.
  ///
  /// Intentionally does **NOT** dispose the shared [coordinator].
  void dispose() {
    _lastOutcome.dispose();
  }
}
