import 'package:flutter/foundation.dart';

/// Local Dart interface for TTS voice announcements (`docs/api_contracts.md`).
///
/// Shares the underlying platform TTS plugin choice with Member 3's
/// `CommunicationTtsService` once approved by Member 1.
abstract interface class AnnouncementService {
  /// True when announcements are recorded in memory rather than spoken aloud.
  bool get isSimulated;

  Future<void> speak(String text, {bool interrupt = false, String? locale});
  Future<void> stop();
}

/// Honest no-op implementation when no TTS plugin is enabled on the platform.
class UnavailableAnnouncementService implements AnnouncementService {
  @override
  bool get isSimulated => false;

  @override
  Future<void> speak(
    String text, {
    bool interrupt = false,
    String? locale,
  }) async {
    // Graceful no-op; UI still renders visual alerts and screen-reader semantics.
  }

  @override
  Future<void> stop() async {}
}

/// Mock TTS service that records spoken utterances for testing & Chrome preview.
class MockAnnouncementService implements AnnouncementService {
  MockAnnouncementService({this.onSpoken});

  final void Function(String text, bool interrupt, String? locale)? onSpoken;
  final List<String> spokenQueue = [];
  bool wasStopped = false;
  final ValueNotifier<String?> lastSpoken = ValueNotifier(null);

  @override
  bool get isSimulated => true;

  @override
  Future<void> speak(
    String text, {
    bool interrupt = false,
    String? locale,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    wasStopped = false;
    if (interrupt) {
      spokenQueue.clear();
    }
    spokenQueue.add(trimmed);
    lastSpoken.value = trimmed;
    onSpoken?.call(trimmed, interrupt, locale);
  }

  @override
  Future<void> stop() async {
    wasStopped = true;
    spokenQueue.clear();
  }

  void dispose() {
    lastSpoken.dispose();
  }
}
