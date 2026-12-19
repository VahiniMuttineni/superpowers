import 'package:flutter/services.dart';

import '../models/blind_assistance_models.dart';

/// Local Dart interface for haptic alerts (`docs/api_contracts.md`).
abstract interface class HapticFeedbackService {
  Future<void> trigger(HapticPattern pattern);
}

/// Real implementation using built-in Flutter `HapticFeedback` — requires zero
/// extra packages or manifest changes and safely no-ops on unsupported platforms.
class FlutterHapticFeedbackService implements HapticFeedbackService {
  const FlutterHapticFeedbackService();

  @override
  Future<void> trigger(HapticPattern pattern) async {
    try {
      switch (pattern) {
        case HapticPattern.light:
          await HapticFeedback.selectionClick();
        case HapticPattern.warning:
          await HapticFeedback.mediumImpact();
        case HapticPattern.urgent:
          await HapticFeedback.heavyImpact();
          await Future<void>.delayed(const Duration(milliseconds: 90));
          await HapticFeedback.heavyImpact();
      }
    } on MissingPluginException {
      // Safe no-op on desktop/web environments without vibrator hardware.
    } catch (_) {
      // Never crash assistive flow if haptic engine is unavailable.
    }
  }
}

/// Mock haptic service that records triggered patterns for unit/widget tests.
class MockHapticFeedbackService implements HapticFeedbackService {
  final List<HapticPattern> triggeredPatterns = [];

  @override
  Future<void> trigger(HapticPattern pattern) async {
    triggeredPatterns.add(pattern);
  }
}
