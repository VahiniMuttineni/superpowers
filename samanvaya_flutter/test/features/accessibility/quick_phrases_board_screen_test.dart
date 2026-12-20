import 'package:flutter/foundation.dart';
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
import 'package:samanvaya/core/services/quick_phrase_service.dart';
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
      final editButton = find.byTooltip('Edit phrase');
      await tester.ensureVisible(editButton);
      await tester.tap(editButton);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('phrase_label_field')),
        'Nearest exit',
      );
      await tester.tap(find.byKey(const Key('phrase_save_button')));
      await tester.pumpAndSettle();
      expect(find.text('Nearest exit'), findsOneWidget);

      // Delete
      final deleteButton = find.byTooltip('Delete phrase');
      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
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

    testWidgets(
      'displays guest mode status without claiming Synced and invokes sign-in callback',
      (tester) async {
        final prefs = MockPreferencesService();
        final quickPhrases = MockQuickPhraseService();
        final speech = MockAacSpeechService();
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        final deps = AppDependencies.mock();
        var signInCalls = 0;
        addTearDown(() {
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
          deps.dispose();
        });

        await tester.pumpWidget(
          wrap(
            deps,
            QuickPhrasesBoardScreen(
              controller: controller,
              onSignInRequested: () => signInCalls++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Guest mode — saved on this device only'),
          findsOneWidget,
        );
        expect(find.text('Synced'), findsNothing);
        expect(find.text('Signed in — account storage'), findsNothing);

        final signInButton = find.byKey(const Key('aac_sign_in_button'));
        expect(signInButton, findsOneWidget);
        await tester.tap(signInButton);
        await tester.pump();
        expect(signInCalls, 1);
      },
    );

    testWidgets(
      'updates status immediately across guest -> signed in -> signed out transitions',
      (tester) async {
        final isAuthed = ValueNotifier<bool>(false);
        final prefs = MockPreferencesService();
        final quickPhrases = _FakeSyncQuickPhraseService(
          items: const <QuickPhraseItem>[
            QuickPhraseItem(
              id: 1,
              label: 'Synced Hello',
              phraseText: 'Hello there',
              category: 'greetings',
              locale: 'en',
              sortOrder: 0,
              isFavorite: false,
              isSynced: true,
            ),
          ],
        );
        final speech = MockAacSpeechService();
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        final deps = AppDependencies.mock();
        addTearDown(() {
          isAuthed.dispose();
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
          deps.dispose();
        });

        await tester.pumpWidget(
          wrap(
            deps,
            QuickPhrasesBoardScreen(
              controller: controller,
              authStateListenable: isAuthed,
              isAuthenticatedProvider: () => isAuthed.value,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Starts in guest mode.
        expect(
          find.text('Guest mode — saved on this device only'),
          findsOneWidget,
        );
        expect(find.text('Synced'), findsNothing);

        // Sign in -> reloads and confirms Synced.
        isAuthed.value = true;
        await tester.pumpAndSettle();
        expect(find.text('Signed in — account storage'), findsOneWidget);
        expect(find.text('Synced'), findsOneWidget);
        expect(
          find.text('Guest mode — saved on this device only'),
          findsNothing,
        );

        // Sign out -> immediately returns to guest mode and clears Synced.
        isAuthed.value = false;
        await tester.pumpAndSettle();
        expect(
          find.text('Guest mode — saved on this device only'),
          findsOneWidget,
        );
        expect(find.text('Synced'), findsNothing);
      },
    );

    testWidgets(
      'displays Pending sync when authenticated phrases have unsynced items',
      (tester) async {
        final isAuthed = ValueNotifier<bool>(true);
        final prefs = MockPreferencesService();
        final quickPhrases = _FakeSyncQuickPhraseService(
          items: const <QuickPhraseItem>[
            QuickPhraseItem(
              id: 10,
              label: 'Offline Draft',
              phraseText: 'Waiting to upload',
              category: 'needs',
              locale: 'en',
              sortOrder: 0,
              isFavorite: false,
              isSynced: false,
            ),
          ],
        );
        final speech = MockAacSpeechService();
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        final deps = AppDependencies.mock();
        addTearDown(() {
          isAuthed.dispose();
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
          deps.dispose();
        });

        await tester.pumpWidget(
          wrap(
            deps,
            QuickPhrasesBoardScreen(
              controller: controller,
              authStateListenable: isAuthed,
              isAuthenticatedProvider: () => isAuthed.value,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Signed in — account storage'), findsOneWidget);
        expect(find.text('Pending sync'), findsOneWidget);
        expect(find.text('Synced'), findsNothing);
      },
    );

    testWidgets(
      'displays Sync failed when authenticated load fails',
      (tester) async {
        final isAuthed = ValueNotifier<bool>(true);
        final prefs = MockPreferencesService();
        final quickPhrases = _FakeSyncQuickPhraseService(shouldFailLoad: true);
        final speech = MockAacSpeechService();
        final controller = QuickPhrasesController(
          quickPhraseService: quickPhrases,
          preferencesService: prefs,
          speechService: speech,
        );
        final deps = AppDependencies.mock();
        addTearDown(() {
          isAuthed.dispose();
          controller.dispose();
          speech.dispose();
          prefs.dispose();
          quickPhrases.dispose();
          deps.dispose();
        });

        await tester.pumpWidget(
          wrap(
            deps,
            QuickPhrasesBoardScreen(
              controller: controller,
              authStateListenable: isAuthed,
              isAuthenticatedProvider: () => isAuthed.value,
            ),
            highContrast: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Signed in — account storage'), findsOneWidget);
        expect(find.text('Sync failed'), findsOneWidget);
        expect(find.text('Synced'), findsNothing);
      },
    );

    testWidgets(
      'mobile hides FAB when no phrases exist, shows FAB once phrase is added, and hides FAB on empty category filter',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final prefs = MockPreferencesService();
        final quickPhrases = MockQuickPhraseService(
          seedPhrases: const <QuickPhraseItem>[],
        );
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

        // Empty state on mobile: single button inside empty card, FAB hidden.
        expect(find.text('No quick phrases saved yet'), findsOneWidget);
        expect(
          find.byKey(const Key('add_first_quick_phrase_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('add_quick_phrase_fab')), findsNothing);

        // Create first phrase using the empty-state button.
        await tester.tap(
          find.byKey(const Key('add_first_quick_phrase_button')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('phrase_label_field')),
          'Water please',
        );
        await tester.enterText(
          find.byKey(const Key('phrase_text_field')),
          'Could I have some water, please?',
        );
        await tester.enterText(
          find.byKey(const Key('phrase_category_field')),
          'needs',
        );
        await tester.tap(find.byKey(const Key('phrase_save_button')));
        await tester.pumpAndSettle();

        // Phrase exists: empty-state button gone, FAB shown.
        expect(find.text('Water please'), findsOneWidget);
        expect(
          find.byKey(const Key('add_first_quick_phrase_button')),
          findsNothing,
        );
        expect(find.byKey(const Key('add_quick_phrase_fab')), findsOneWidget);

        // Filter to a category with no matching phrases -> single button only.
        await tester.tap(find.widgetWithText(ChoiceChip, 'greetings'));
        await tester.pumpAndSettle();
        expect(find.text('No phrases in "greetings"'), findsOneWidget);
        expect(
          find.byKey(const Key('add_first_quick_phrase_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('add_quick_phrase_fab')), findsNothing);
      },
    );

    testWidgets(
      'desktop (>= 720dp) preserves floating Add phrase button when empty',
      (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1024, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final prefs = MockPreferencesService();
        final quickPhrases = MockQuickPhraseService(
          seedPhrases: const <QuickPhraseItem>[],
        );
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

        expect(
          find.byKey(const Key('add_first_quick_phrase_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('add_quick_phrase_fab')), findsOneWidget);
      },
    );
  });
}

class _FakeSyncQuickPhraseService implements QuickPhraseService {
  _FakeSyncQuickPhraseService({
    List<QuickPhraseItem> items = const <QuickPhraseItem>[],
    this.shouldFailLoad = false,
  }) : _notifier = ValueNotifier<List<QuickPhraseItem>>(items);

  final ValueNotifier<List<QuickPhraseItem>> _notifier;
  final bool shouldFailLoad;

  @override
  ValueListenable<List<QuickPhraseItem>> get phrases => _notifier;

  @override
  Future<void> load({String? category}) async {
    if (shouldFailLoad) {
      throw Exception('Simulated network failure');
    }
    _notifier.value = List<QuickPhraseItem>.unmodifiable(_notifier.value);
  }

  @override
  Future<QuickPhraseItem> add(QuickPhraseDraft draft) async {
    throw UnimplementedError();
  }

  @override
  Future<QuickPhraseItem> update(int id, QuickPhraseDraft draft) async {
    throw UnimplementedError();
  }

  @override
  Future<void> remove(int id) async {
    throw UnimplementedError();
  }

  @override
  void dispose() {
    _notifier.dispose();
  }
}
