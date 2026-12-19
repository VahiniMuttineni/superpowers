// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/services/accessibility_profile_service.dart';
import 'package:samanvaya/core/services/app_shell_contract.dart';
import 'package:samanvaya/core/services/mock_preferences_service.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/features/accessibility/screens/accessibility_profile_screen.dart';

void main() {
  Widget wrap(
    AppDependencies deps,
    Widget child, {
    bool highContrast = false,
    double textScale = 1.0,
  }) {
    return AppDependenciesScope(
      dependencies: deps,
      child: MaterialApp(
        theme: AppTheme.build(highContrast: highContrast, textScale: textScale),
        home: Builder(
          builder: (context) => AppTheme.applyAccessibilityMediaQuery(
            context: context,
            textScale: textScale,
            reduceMotion: false,
            child: child,
          ),
        ),
      ),
    );
  }

  group('AccessibilityProfileScreen', () {
    testWidgets('shows Guest profile, toggles shared preferences, and resets', (
      tester,
    ) async {
      final deps = AppDependencies.mock();
      addTearDown(deps.dispose);

      await tester.pumpWidget(
        wrap(deps, const AccessibilityProfileScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Guest'), findsOneWidget);
      expect(find.text('Guest mode'), findsOneWidget);
      expect(find.text('Profile read-only'), findsOneWidget);

      final highContrastSwitch = find.descendant(
        of: find.byKey(const Key('pref_high_contrast')),
        matching: find.byType(Switch),
      );
      await tester.ensureVisible(highContrastSwitch);
      await tester.tap(highContrastSwitch);
      await tester.pumpAndSettle();

      expect(deps.preferencesService.state.value.current.highContrast, isTrue);
      expect(deps.preferencesService.state.value.isDirty, isTrue);

      final resetButton = find.byKey(const Key('pref_reset_button'));
      await tester.ensureVisible(resetButton);
      await tester.tap(resetButton);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('confirm_reset_preferences_button')),
      );
      await tester.pumpAndSettle();

      expect(deps.preferencesService.state.value.current.highContrast, isFalse);
    });

    testWidgets(
      'shows signed-in profile and warns before disabling all alerts',
      (
        tester,
      ) async {
        final deps = AppDependencies.mock(
          initialProfile: const UserDisplayProfile(
            displayName: 'Asha',
            email: 'asha@example.com',
            isGuest: false,
          ),
          initialPreferences: const UserPreferencesDraft(
            audioAlertsEnabled: true,
            hapticAlertsEnabled: false,
            visualAlertsEnabled: false,
          ),
        );
        addTearDown(deps.dispose);

        await tester.pumpWidget(
          wrap(deps, const AccessibilityProfileScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.text('Asha'), findsOneWidget);
        expect(find.text('asha@example.com'), findsOneWidget);

        final audioSwitch = find.descendant(
          of: find.byKey(const Key('pref_audio_alerts')),
          matching: find.byType(Switch),
        );
        await tester.ensureVisible(audioSwitch);
        await tester.tap(audioSwitch);
        await tester.pumpAndSettle();

        expect(find.text('All alert channels will be off'), findsOneWidget);
        await tester.tap(find.byKey(const Key('alert_warning_keep_button')));
        await tester.pumpAndSettle();
        expect(
          deps.preferencesService.state.value.current.audioAlertsEnabled,
          isTrue,
        );
      },
    );

    testWidgets('renders conflict banner and resolves keep-local vs server', (
      tester,
    ) async {
      final prefs = MockPreferencesService(
        initialDraft: const UserPreferencesDraft(highContrast: false),
      );
      await prefs.syncWithServer(); // v1
      prefs.simulateRemoteServerUpdate(
        const UserPreferencesDraft(highContrast: true, preferredLanguage: 'hi'),
      ); // server v2
      await prefs.update(
        const UserPreferencesDraft(
          sensoryFriendlyMode: true,
          preferredLanguage: 'en',
        ),
      );
      await prefs.syncWithServer(); // creates conflict

      final deps = AppDependencies(
        config: AppDependencies.mock().config,
        preferencesService: prefs,
        quickPhraseService: AppDependencies.mock().quickPhraseService,
        accessibilityProfileService:
            AppDependencies.mock().accessibilityProfileService,
        isMockMode: true,
      );
      addTearDown(deps.dispose);

      await tester.pumpWidget(wrap(deps, const AccessibilityProfileScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Preference sync conflict'), findsOneWidget);
      expect(find.text('Keep my changes'), findsOneWidget);
      expect(find.text('Use server copy'), findsOneWidget);

      // Keep local preserves sensoryFriendlyMode: true and bumps server to v3
      await tester.tap(find.byKey(const Key('conflict_keep_local_button')));
      await tester.pumpAndSettle();

      expect(find.text('Preference sync conflict'), findsNothing);
      expect(prefs.state.value.current.sensoryFriendlyMode, isTrue);
      expect(prefs.state.value.baseServerVersion, 3);
    });

    testWidgets('validates BCP-47 language tag dialog', (tester) async {
      final deps = AppDependencies.mock();
      addTearDown(deps.dispose);

      await tester.pumpWidget(wrap(deps, const AccessibilityProfileScreen()));
      await tester.pumpAndSettle();

      final langTile = find.byKey(const Key('pref_language_tile'));
      await tester.ensureVisible(langTile);
      await tester.tap(langTile);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('preferred_language_dialog_field')),
        'invalid locale!!',
      );
      await tester.tap(find.byKey(const Key('locale_dialog_save_button')));
      await tester.pump();
      expect(
        find.text('Must be a non-empty BCP-47 language tag (max 16 chars).'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('preferred_language_dialog_field')),
        'en-IN',
      );
      await tester.tap(find.byKey(const Key('locale_dialog_save_button')));
      await tester.pumpAndSettle();

      expect(
        deps.preferencesService.state.value.current.preferredLanguage,
        'en-IN',
      );
    });

    testWidgets(
      'renders cleanly at 360px with highContrast and textScale 2.0',
      (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final deps = AppDependencies.mock();
        addTearDown(deps.dispose);

        await tester.pumpWidget(
          wrap(
            deps,
            const AccessibilityProfileScreen(),
            highContrast: true,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
