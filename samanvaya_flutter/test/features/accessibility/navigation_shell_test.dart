// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/routes/app_routes.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/services/app_shell_contract.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/navigation/app_shell.dart';

void main() {
  group('SamanvayaHomeShell', () {
    test('satisfies Member 1 AppShellBuilder contract', () {
      Widget shellBuilder(AppDependencies dependencies) =>
          SamanvayaHomeShell(dependencies: dependencies);
      final AppShellBuilder contract = shellBuilder;
      expect(contract, isNotNull);
    });

    testWidgets(
      'uses icons-only bottom nav on phone and navigates tabs & subroutes',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final deps = AppDependencies.mock();
        addTearDown(deps.dispose);

        await tester.pumpWidget(SamanvayaHomeShell(dependencies: deps));
        await tester.pumpAndSettle();

        final mobileNav = find.byKey(const Key('shell_mobile_bottom_nav'));
        expect(mobileNav, findsOneWidget);
        expect(
          find.descendant(of: mobileNav, matching: find.byType(Text)),
          findsNothing,
        );
        expect(find.byType(NavigationRail), findsNothing);

        // Member 2 placeholder tab
        await tester.tap(find.byTooltip('Blind & Visual Assistance'));
        await tester.pumpAndSettle();
        expect(find.text('Temporary placeholder · Member 2'), findsOneWidget);

        // Member 3 placeholder tab
        await tester.tap(find.byTooltip('Deaf & Sign Communication'));
        await tester.pumpAndSettle();
        expect(find.text('Temporary placeholder · Member 3'), findsOneWidget);

        // Environmental tab
        await tester.tap(find.byTooltip('Environmental & Weather'));
        await tester.pumpAndSettle();
        expect(find.text('Environmental'), findsOneWidget);

        // Accessibility tab + navigate to Profile & Preferences
        await tester.tap(find.byTooltip('Accessibility Hub'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('shell_profile_button')));
        await tester.pumpAndSettle();
        expect(find.text('Profile & Preferences'), findsOneWidget);

        // Navigate back and open Quick Phrases board
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('shell_open_quick_phrases_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Quick Phrases'), findsOneWidget);
        expect(find.text('Tap any phrase to speak it aloud'), findsOneWidget);

        // Navigate back and open Visual Schedule
        await tester.pageBack();
        await tester.pumpAndSettle();
        final openSchedule = find.byKey(
          const Key('open_visual_schedule_button'),
        );
        await tester.ensureVisible(openSchedule);
        await tester.tap(openSchedule);
        await tester.pumpAndSettle();
        expect(find.text('Visual Schedule'), findsOneWidget);
      },
    );

    testWidgets('uses top navigation bar on desktop and updates theme live', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final deps = AppDependencies.mock();
      addTearDown(deps.dispose);

      await tester.pumpWidget(SamanvayaHomeShell(dependencies: deps));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('shell_top_nav_bar')), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NavigationBar), findsNothing);

      // Mutate shared PreferencesService and verify live rebuild with zero errors
      await deps.preferencesService.update(
        const UserPreferencesDraft(
          highContrast: true,
          sensoryFriendlyMode: true,
          simplifiedLayout: true,
          reduceMotion: true,
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    test('maps documented routes to exact SpeechOwner values', () {
      expect(
        AppRoutes.speechOwnerForRoute(AppRoutes.blindAssistance),
        SpeechOwner.blindAssistance,
      );
      expect(
        AppRoutes.speechOwnerForRoute(AppRoutes.signCommunication),
        SpeechOwner.signCommunication,
      );
      expect(
        AppRoutes.speechOwnerForRoute(AppRoutes.environmental),
        SpeechOwner.environmental,
      );
      expect(
        AppRoutes.speechOwnerForRoute(AppRoutes.quickPhrases),
        SpeechOwner.aacCommunication,
      );
      expect(AppRoutes.speechOwnerForRoute(AppRoutes.accessibility), isNull);
      expect(AppRoutes.speechOwnerForRoute(AppRoutes.signIn), isNull);
    });

    testWidgets('stops previous module speech on tab and route switches', (
      tester,
    ) async {
      final coordinator = MockSpeechCoordinator(manualCompletion: true);
      final deps = AppDependencies.mock(speechCoordinator: coordinator);
      addTearDown(deps.dispose);

      await tester.pumpWidget(SamanvayaHomeShell(dependencies: deps));
      await tester.pumpAndSettle();

      // Switch to Environment tab and start an automatic environmental alert.
      final envTab = find.byTooltip('Environmental & Weather');
      await tester.ensureVisible(envTab);
      await tester.tap(envTab);
      await tester.pumpAndSettle();

      final envFuture = coordinator.speak(
        const SpeechRequest(
          owner: SpeechOwner.environmental,
          text: 'Heat advisory',
          priority: SpeechPriority.automatic,
        ),
      );
      expect(coordinator.state.value.isSpeaking, isTrue);

      // Switching away stops previous module speech immediately.
      final accTab = find.byTooltip('Accessibility Hub');
      await tester.ensureVisible(accTab);
      await tester.tap(accTab);
      await tester.pumpAndSettle();
      expect(await envFuture, SpeechOutcome.cancelled);

      // Delayed automatic alert from departed module is skipped.
      final lateAuto = await coordinator.speak(
        const SpeechRequest(
          owner: SpeechOwner.environmental,
          text: 'Late wind note',
          priority: SpeechPriority.automatic,
        ),
      );
      expect(lateAuto, SpeechOutcome.skippedInactiveModule);

      // Pushing Quick Phrases activates aacCommunication and plays explicitly.
      await tester.tap(
        find.byKey(const Key('shell_open_quick_phrases_button')),
      );
      await tester.pumpAndSettle();

      final speakBtn = find.byKey(const ValueKey<String>('speak_phrase_1'));
      await tester.tap(speakBtn);
      await tester.pump();
      expect(coordinator.state.value.isSpeaking, isTrue);
      expect(coordinator.state.value.activeOwner, SpeechOwner.aacCommunication);
      expect(coordinator.state.value.activePriority, SpeechPriority.explicit);

      // Popping back stops AAC speech cleanly.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(coordinator.state.value.isSpeaking, isFalse);
    });
  });
}
