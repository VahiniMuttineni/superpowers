import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';

import '../models/blind_assistance_models.dart';
import 'announcement_service.dart';
import 'coordinated_announcement_service.dart';
import 'haptic_feedback_service.dart';

/// Combines TTS + haptics while honoring `PreferencesService` flags and
/// throttling repeated identical announcements (`docs/api_contracts.md`).
abstract interface class ProximityAlertFeedbackService {
  Future<VisualAlertBanner?> notify(DetectedItem item);
}

/// Default implementation reading live preferences from Member 1's
/// [PreferencesService] (falls back to safe accessible defaults when null).
class DefaultProximityAlertFeedbackService
    implements ProximityAlertFeedbackService {
  DefaultProximityAlertFeedbackService({
    required this.announcementService,
    required this.hapticFeedbackService,
    this.preferencesService,
    this.standardCooldown = const Duration(seconds: 4),
    this.sensoryFriendlyCooldown = const Duration(seconds: 7),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AnnouncementService announcementService;
  final HapticFeedbackService hapticFeedbackService;
  final PreferencesService? preferencesService;
  final Duration standardCooldown;
  final Duration sensoryFriendlyCooldown;
  final DateTime Function() _clock;

  final Map<String, DateTime> _lastNotifiedAt = {};

  @override
  Future<VisualAlertBanner?> notify(DetectedItem item) async {
    final prefs =
        preferencesService?.state.value.current ?? const UserPreferencesDraft();
    final now = _clock();
    final key = '${item.label.toLowerCase()}|${item.relativePosition.name}';
    final cooldown = prefs.sensoryFriendlyMode
        ? sensoryFriendlyCooldown
        : standardCooldown;

    final previous = _lastNotifiedAt[key];
    final isUrgentEscalation = item.proximityHint == ProximityLevel.near;
    if (previous != null &&
        now.difference(previous) < cooldown &&
        !isUrgentEscalation) {
      return null;
    }
    _lastNotifiedAt[key] = now;

    final pattern = _patternFor(
      item,
      sensoryFriendly: prefs.sensoryFriendlyMode,
    );
    final message = item.toAnnouncement();

    if (prefs.audioAlertsEnabled) {
      final locale = prefs.voiceLocale ?? prefs.preferredLanguage;
      final interrupt =
          item.proximityHint == ProximityLevel.near &&
          !prefs.sensoryFriendlyMode;
      final ann = announcementService;
      if (ann is CoordinatedAnnouncementService) {
        await ann.speakWithPriority(
          message,
          priority: SpeechPriority.automatic,
          interrupt: interrupt,
          locale: locale,
        );
      } else {
        await ann.speak(
          message,
          interrupt: interrupt,
          locale: locale,
        );
      }
    }

    if (prefs.hapticAlertsEnabled) {
      await hapticFeedbackService.trigger(pattern);
    }

    if (!prefs.visualAlertsEnabled) {
      return null;
    }

    return VisualAlertBanner(
      message: message,
      severity: pattern,
      timestamp: now,
      isSimulated: item.isSimulated,
    );
  }

  HapticPattern _patternFor(
    DetectedItem item, {
    required bool sensoryFriendly,
  }) {
    if (item.proximityHint == ProximityLevel.near) {
      return sensoryFriendly ? HapticPattern.warning : HapticPattern.urgent;
    }
    if (item.proximityHint == ProximityLevel.medium) {
      return sensoryFriendly ? HapticPattern.light : HapticPattern.warning;
    }
    return HapticPattern.light;
  }

  void clearCooldowns() => _lastNotifiedAt.clear();
}

/// Lightweight mock recording notified items for tests.
class MockProximityAlertFeedbackService
    implements ProximityAlertFeedbackService {
  final List<DetectedItem> notifiedItems = [];

  @override
  Future<VisualAlertBanner?> notify(DetectedItem item) async {
    notifiedItems.add(item);
    return VisualAlertBanner(
      message: item.toAnnouncement(),
      severity: item.proximityHint == ProximityLevel.near
          ? HapticPattern.urgent
          : HapticPattern.light,
      timestamp: DateTime.now(),
      isSimulated: item.isSimulated,
    );
  }
}
