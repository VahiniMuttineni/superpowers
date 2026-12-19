// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/features/accessibility/models/sensory_profile.dart';
import 'package:samanvaya/features/accessibility/screens/accessibility_home_screen.dart';

void main() {
  Widget wrap(
    Widget child, {
    bool highContrast = false,
    bool sensoryFriendlyMode = false,
    bool simplifiedLayout = false,
    bool reduceMotion = false,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: AppTheme.build(
        highContrast: highContrast,
        sensoryFriendlyMode: sensoryFriendlyMode,
        simplifiedLayout: simplifiedLayout,
        reduceMotion: reduceMotion,
        textScale: textScale,
      ),
      home: Builder(
        builder: (context) => AppTheme.applyAccessibilityMediaQuery(
          context: context,
          textScale: textScale,
          reduceMotion: reduceMotion,
          child: child,
        ),
      ),
    );
  }

  group('AccessibilityHomeScreen', () {
    testWidgets('invokes visual schedule and sensory profile callbacks', (
      tester,
    ) async {
      var openedSchedule = false;
      SensoryProfile? latestProfile;

      await tester.pumpWidget(
        wrap(
          AccessibilityHomeScreen(
            onOpenVisualSchedule: () => openedSchedule = true,
            onSensoryProfileChanged: (profile) => latestProfile = profile,
          ),
        ),
      );

      final scheduleButton = find.byKey(
        const Key('open_visual_schedule_button'),
      );
      await tester.ensureVisible(scheduleButton);
      await tester.tap(scheduleButton);
      await tester.pump();
      expect(openedSchedule, isTrue);

      final sensoryToggle = find.descendant(
        of: find.byKey(const Key('toggle_sensory_friendly')),
        matching: find.byType(Switch),
      );
      await tester.ensureVisible(sensoryToggle);
      await tester.tap(sensoryToggle);
      await tester.pump();
      expect(latestProfile?.sensoryFriendlyMode, isTrue);
    });

    testWidgets('warns before disabling all three alert channels', (
      tester,
    ) async {
      var callbackCalls = 0;
      bool? lastAudio;

      await tester.pumpWidget(
        wrap(
          AccessibilityHomeScreen(
            initialAudioAlertsEnabled: true,
            initialHapticAlertsEnabled: false,
            initialVisualAlertsEnabled: false,
            onAlertChannelsChanged:
                ({
                  required audioEnabled,
                  required hapticEnabled,
                  required visualEnabled,
                }) {
                  callbackCalls++;
                  lastAudio = audioEnabled;
                },
          ),
        ),
      );

      final audioSwitch = find.descendant(
        of: find.byKey(const Key('toggle_audio_alerts')),
        matching: find.byType(Switch),
      );
      await tester.ensureVisible(audioSwitch);
      await tester.tap(audioSwitch);
      await tester.pumpAndSettle();

      expect(find.text('All alert channels will be off'), findsOneWidget);
      await tester.tap(find.byKey(const Key('alert_warning_keep_button')));
      await tester.pumpAndSettle();
      expect(callbackCalls, 0);

      await tester.tap(audioSwitch);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('alert_warning_disable_button')));
      await tester.pumpAndSettle();
      expect(callbackCalls, 1);
      expect(lastAudio, isFalse);
    });

    testWidgets('selects and adds local quick phrases via callbacks', (
      tester,
    ) async {
      LocalQuickPhrasePreview? selected;

      await tester.pumpWidget(
        wrap(
          AccessibilityHomeScreen(
            onQuickPhraseSelected: (phrase) => selected = phrase,
          ),
        ),
      );

      final phraseText = find.text('Need help');
      await tester.ensureVisible(phraseText);
      await tester.tap(phraseText);
      await tester.pump();
      expect(selected?.label, 'Need help');

      final addButton = find.byKey(const Key('add_quick_phrase_button'));
      await tester.ensureVisible(addButton);
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('phrase_label_field')),
        'Rest break',
      );
      await tester.enterText(
        find.byKey(const Key('phrase_text_field')),
        'I need a short break.',
      );
      await tester.tap(find.byKey(const Key('phrase_save_button')));
      await tester.pumpAndSettle();

      expect(find.text('Rest break'), findsOneWidget);
    });

    testWidgets(
      'renders cleanly at phone and desktop widths at textScale 2.0',
      (
        tester,
      ) async {
        // Phone viewport
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          wrap(
            const AccessibilityHomeScreen(),
            highContrast: true,
            sensoryFriendlyMode: true,
            simplifiedLayout: true,
            reduceMotion: true,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Desktop viewport
        tester.view.physicalSize = const Size(1024, 800);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'invokes profile, quick phrases, and environmental navigation callbacks',
      (tester) async {
        var openedProfile = false;
        var openedPhrases = false;
        var openedEnvironmental = false;

        await tester.pumpWidget(
          wrap(
            AccessibilityHomeScreen(
              onOpenProfile: () => openedProfile = true,
              onOpenQuickPhrases: () => openedPhrases = true,
              onOpenEnvironmental: () => openedEnvironmental = true,
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('home_open_profile_button')));
        await tester.tap(
          find.byKey(const Key('home_open_quick_phrases_button')),
        );
        await tester.tap(
          find.byKey(const Key('home_open_environmental_button')),
        );
        await tester.pump();

        expect(openedProfile, isTrue);
        expect(openedPhrases, isTrue);
        expect(openedEnvironmental, isTrue);
      },
    );
  });
}
