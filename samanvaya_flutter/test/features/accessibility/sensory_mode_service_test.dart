import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/mock_preferences_service.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/features/accessibility/services/sensory_mode_service.dart';

void main() {
  group('PreferencesSensoryModeService', () {
    test(
      'mirrors and delegates all sensory flags to PreferencesService',
      () async {
        final prefs = MockPreferencesService();
        final sensory = PreferencesSensoryModeService(
          preferencesService: prefs,
        );
        addTearDown(() {
          sensory.dispose();
          prefs.dispose();
        });

        expect(sensory.activeProfile.value.sensoryFriendlyMode, isFalse);

        await sensory.setSensoryFriendlyMode(true);
        await sensory.setSimplifiedLayout(true);
        await sensory.setReduceMotion(true);
        await sensory.setHighContrast(true);

        expect(prefs.state.value.current.sensoryFriendlyMode, isTrue);
        expect(prefs.state.value.current.simplifiedLayout, isTrue);
        expect(prefs.state.value.current.reduceMotion, isTrue);
        expect(prefs.state.value.current.highContrast, isTrue);
        expect(prefs.state.value.isDirty, isTrue);

        expect(sensory.activeProfile.value.sensoryFriendlyMode, isTrue);
        expect(sensory.activeProfile.value.simplifiedLayout, isTrue);
        expect(sensory.activeProfile.value.reduceMotion, isTrue);
        expect(sensory.activeProfile.value.highContrast, isTrue);
      },
    );

    test(
      'reflects external updates made directly on PreferencesService',
      () async {
        final prefs = MockPreferencesService();
        final sensory = PreferencesSensoryModeService(
          preferencesService: prefs,
        );
        addTearDown(() {
          sensory.dispose();
          prefs.dispose();
        });

        await prefs.update(
          const UserPreferencesDraft(
            highContrast: true,
            textScale: 1.8,
          ),
        );

        expect(sensory.activeProfile.value.highContrast, isTrue);
        expect(sensory.activeProfile.value.textScale, 1.8);
      },
    );
  });
}
