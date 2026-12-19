// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/services/app_shell_contract.dart';
import 'package:samanvaya/core/services/mock_preferences_service.dart';
import 'package:samanvaya/core/services/mock_quick_phrase_service.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/features/accessibility/providers/quick_phrases_controller.dart';
import 'package:samanvaya/features/accessibility/screens/quick_phrases_board_screen.dart';
import 'package:samanvaya/features/accessibility/services/aac_speech_service.dart';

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

  group('QuickPhrasesBoardScreen', () {
    testWidgets('speaks phrase even when audioAlertsEnabled is false', (
      tester,
    ) async {
      final prefs = MockPreferencesService(
        initialDraft: const UserPreferencesDraft(audioAlertsEnabled: false),
      );
      final quickPhrases = MockQuickPhraseService();
      final speech = MockAacSpeechService(autoComplete: false);
      final controller = QuickPhrasesController(
        quickPhraseService: quickPhrases,
        preferencesService: prefs,
        speechService: speech,
      );
      final deps = AppDependencies.mock();
      addTearDown(() {
        controller.dispose();
        speech.dispose();
        prefs.dispose();
        quickPhrases.dispose();
        deps.dispose();
      });

      await tester.pumpWidget(
        wrap(deps, QuickPhrasesBoardScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Need Help'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('speak_phrase_1')));
      await tester.pumpAndSettle();

      expect(
        speech.spokenTexts,
        <String>['Excuse me, could you please help me?'],
      );
      expect(find.byKey(const Key('aac_stop_speech_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('aac_stop_speech_button')));
      await tester.pumpAndSettle();
      expect(speech.stopCallCount, 1);
    });

    testWidgets('supports add, edit, filter, and delete phrase flows', (
      tester,
    ) async {
      final prefs = MockPreferencesService();
      final quickPhrases = MockQuickPhraseService();
      final speech = MockAacSpeechService();
      final controller = QuickPhrasesController(
        quickPhraseService: quickPhrases,
        preferencesService: prefs,
        speechService: speech,
      );
      final deps = AppDependencies.mock();
      addTearDown(() {
        controller.dispose();
        speech.dispose();
        prefs.dispose();
        quickPhrases.dispose();
        deps.dispose();
      });

      await tester.pumpWidget(
        wrap(deps, QuickPhrasesBoardScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Add
      await tester.tap(find.byKey(const Key('add_quick_phrase_fab')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('phrase_label_field')),
        'Exit please',
      );
      await tester.enterText(
        find.byKey(const Key('phrase_text_field')),
        'Where is the nearest exit?',
      );
      await tester.enterText(
        find.byKey(const Key('phrase_category_field')),
        'general',
      );
      await tester.tap(find.byKey(const Key('phrase_save_button')));
      await tester.pumpAndSettle();
      expect(find.text('Exit please'), findsOneWidget);

      // Filter to general
      await tester.tap(find.widgetWithText(ChoiceChip, 'general'));
      await tester.pumpAndSettle();
      expect(find.text('Exit please'), findsOneWidget);
      expect(find.text('Need Help'), findsNothing);

      // Edit
      await tester.tap(find.byTooltip('Edit phrase'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('phrase_label_field')),
        'Nearest exit',
      );
      await tester.tap(find.byKey(const Key('phrase_save_button')));
      await tester.pumpAndSettle();
      expect(find.text('Nearest exit'), findsOneWidget);

      // Delete
      await tester.tap(find.byTooltip('Delete phrase'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_phrase_button')));
      await tester.pumpAndSettle();
      expect(find.text('No phrases in "general"'), findsOneWidget);
    });

    testWidgets('shows unavailable notice without hiding phrases', (
      tester,
    ) async {
      final prefs = MockPreferencesService();
      final quickPhrases = MockQuickPhraseService();
      final speech = MockAacSpeechService(simulateUnavailable: true);
      final controller = QuickPhrasesController(
        quickPhraseService: quickPhrases,
        preferencesService: prefs,
        speechService: speech,
      );
      final deps = AppDependencies.mock();
      addTearDown(() {
        controller.dispose();
        speech.dispose();
        prefs.dispose();
        quickPhrases.dispose();
        deps.dispose();
      });

      await tester.pumpWidget(
        wrap(deps, QuickPhrasesBoardScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Need Help'));
      await tester.pumpAndSettle();

      expect(find.text('Speech unavailable on this device'), findsOneWidget);
      expect(
        find.text('Excuse me, could you please help me?'),
        findsOneWidget,
      );
    });

    testWidgets(
      'renders cleanly at phone and desktop widths at textScale 2.0',
      (
        tester,
      ) async {
        final prefs = MockPreferencesService();
        final quickPhrases = MockQuickPhraseService();
        final speech = MockAacSpeechService();
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        final deps = AppDependencies.mock();
        addTearDown(() {
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
          deps.dispose();
        });

        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          wrap(
            deps,
            QuickPhrasesBoardScreen(controller: controller),
            highContrast: true,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        tester.view.physicalSize = const Size(1024, 800);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
