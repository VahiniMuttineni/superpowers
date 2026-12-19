import 'package:flutter/foundation.dart';

/// Identifies which Samanvaya module currently owns shared TTS playback.
enum SpeechOwner {
  /// Member 2: object, person, obstacle, and OCR voice announcements.
  blindAssistance,

  /// Member 3: sign-to-speech and typed communication speech output.
  signCommunication,

  /// Member 4: explicit AAC quick-phrase board speech output.
  aacCommunication,

  /// Member 4: optional spoken environmental alerts.
  environmental,

  /// Shared/system-level accessibility prompts.
  system,
}

/// Distinguishes user-initiated speech from automatic background alerts.
///
/// Priority rules enforced by every [SpeechCoordinator] implementation:
/// - [explicit] speech (e.g., AAC phrases, typed speech, "Read aloud")
///   **preempts** active [automatic] speech and any earlier [explicit] speech.
/// - [explicit] speech is **never** gated by `audioAlertsEnabled`.
/// - [automatic] speech **never** interrupts active [explicit] speech.
/// - [automatic] speech preempts another active [automatic] utterance only when
///   [SpeechRequest.interrupt] is `true`.
enum SpeechPriority {
  automatic,
  explicit,
}

/// Terminal outcome returned by [SpeechCoordinator.speak].
enum SpeechOutcome {
  /// Utterance played to completion.
  completed,

  /// Request was skipped because higher-priority or non-interruptible speech
  /// was already active.
  skippedBusy,

  /// Request was skipped because the module is no longer active for automatic
  /// announcements after a navigation/module switch.
  skippedInactiveModule,

  /// Request contained empty/whitespace-only text and was ignored.
  skippedEmpty,

  /// Playback was preempted, stopped by owner, cancelled on module switch, or
  /// interrupted by disposal.
  cancelled,

  /// Platform TTS engine was unavailable or failed gracefully.
  unavailable,
}

/// Immutable request submitted to a [SpeechCoordinator].
@immutable
class SpeechRequest {
  const SpeechRequest({
    required this.owner,
    required this.text,
    this.priority = SpeechPriority.automatic,
    this.locale,
    this.interrupt = false,
    this.speechRate,
    this.pitch,
  });

  final SpeechOwner owner;
  final String text;
  final SpeechPriority priority;
  final String? locale;
  final bool interrupt;
  final double? speechRate;
  final double? pitch;
}

/// Observable playback state published by [SpeechCoordinator].
///
/// Strictly ephemeral in-memory state: [activeText] is never persisted or
/// logged, and clears to `null` when idle, cancelled, failed, or disposed.
@immutable
class SpeechPlaybackState {
  const SpeechPlaybackState({
    required this.isSpeaking,
    this.activeOwner,
    this.activePriority,
    this.activeLocale,
    this.activeText,
    this.lastError,
  });

  static const SpeechPlaybackState idle = SpeechPlaybackState(
    isSpeaking: false,
  );

  final bool isSpeaking;
  final SpeechOwner? activeOwner;
  final SpeechPriority? activePriority;
  final String? activeLocale;
  final String? activeText;
  final String? lastError;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SpeechPlaybackState &&
            isSpeaking == other.isSpeaking &&
            activeOwner == other.activeOwner &&
            activePriority == other.activePriority &&
            activeLocale == other.activeLocale &&
            activeText == other.activeText &&
            lastError == other.lastError;
  }

  @override
  int get hashCode => Object.hash(
    isSpeaking,
    activeOwner,
    activePriority,
    activeLocale,
    activeText,
    lastError,
  );
}

/// Shared coordinator controlling Samanvaya's single TTS engine across
/// Members 2, 3, and 4 to prevent overlapping playback and prioritize explicit
/// user speech (such as AAC phrases) over automatic alerts.
abstract interface class SpeechCoordinator {
  /// Observable current playback owner, priority, locale, and last error.
  ValueListenable<SpeechPlaybackState> get state;

  /// Requests playback of [request] under priority, ownership, and
  /// serialization rules.
  Future<SpeechOutcome> speak(SpeechRequest request);

  /// Stops active playback **only** if [owner] currently owns it.
  Future<void> stopForOwner(SpeechOwner owner);

  /// Unconditionally stops any active playback regardless of owner.
  Future<void> stopAll();

  /// Cancels active playback when the user switches to a different module and
  /// blocks subsequent delayed [SpeechPriority.automatic] announcements from
  /// inactive modules.
  ///
  /// Passing `null` stops playback unconditionally and blocks automatic
  /// feature announcements (e.g., leaving all speech screens or backgrounding
  /// the app). [SpeechOwner.system] prompts and direct [SpeechPriority.explicit]
  /// requests are not blocked by the module filter.
  Future<void> onActiveModuleChanged(SpeechOwner? activeOwner);

  /// Releases handlers, listeners, and engine resources owned by this
  /// coordinator.
  void dispose();
}
