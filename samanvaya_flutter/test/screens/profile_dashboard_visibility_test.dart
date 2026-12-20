// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/routes/app_routes.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/models/assistance_profile.dart';
import 'package:samanvaya/core/services/anonymous_auth_service.dart';
import 'package:samanvaya/core/services/assistance_profile_store.dart';
import 'package:samanvaya/core/services/local_key_value_store.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/quick_phrase_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/features/environmental/screens/environmental_screen.dart';
import 'package:samanvaya/features/sign_communication/screens/sign_communication_screen.dart';
import 'package:samanvaya/features/sign_communication/services/mock_sign_avatar_service.dart';
import 'package:samanvaya/features/sign_communication/services/mock_speech_to_text_service.dart';
import 'package:samanvaya/features/sign_communication/services/pending_review_drafts.dart';
import 'package:samanvaya/features/sign_communication/widgets/live_captions_panel.dart';
import 'package:samanvaya/features/sign_communication/widgets/text_to_sign_panel.dart';
import 'package:samanvaya/main.dart';
import 'package:samanvaya/navigation/app_shell.dart';
import 'package:samanvaya/screens/profile_selection_screen.dart';

class _InMemoryStore implements LocalKeyValueStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> readString(String key) async => _values[key];

  @override
  Future<void> writeString(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _values.remove(key);
  }
}

void main() {
  AppDependencies createDeps() {
    return AppDependencies.mock(speechCoordinator: MockSpeechCoordinator());
  }

  group('AssistanceProfile centralized visibility configuration', () {
    test('defines distinct tab sets and route guards for every profile', () {
      expect(
        AssistanceProfile.visual.visibleTabIndices,
        equals(const <int>[0, 2, 3]),
      );
      expect(AssistanceProfile.visual.defaultCanonicalTabIndex, 0);
      expect(AssistanceProfile.visual.showBlindAssistance, isTrue);
      expect(AssistanceProfile.visual.showEnvironmentalNavigation, isTrue);
      expect(AssistanceProfile.visual.showWeatherSummary, isTrue);
      expect(AssistanceProfile.visual.autoVoiceNavigationByDefault, isTrue);
      expect(AssistanceProfile.visual.showLiveCaptions, isFalse);
      expect(AssistanceProfile.visual.showTextToSign, isFalse);
      expect(AssistanceProfile.visual.showAacCommunication, isFalse);
      expect(
        AssistanceProfile.visual.isRouteAllowed(AppRoutes.blindAssistance),
        isTrue,
      );
      expect(
        AssistanceProfile.visual.isRouteAllowed(AppRoutes.environmental),
        isTrue,
      );
      expect(
        AssistanceProfile.visual.isRouteAllowed(AppRoutes.liveCaptions),
        isFalse,
      );
      expect(
        AssistanceProfile.visual.isRouteAllowed(AppRoutes.textToSign),
        isFalse,
      );
      expect(
        AssistanceProfile.visual.isRouteAllowed(AppRoutes.quickPhrases),
        isFalse,
      );

      // Hearing Assistance has 4 independent tabs with Live Captions default.
      expect(
        AssistanceProfile.hearing.visibleTabIndices,
        equals(const <int>[5, 1, 2, 3]),
      );
      expect(AssistanceProfile.hearing.defaultCanonicalTabIndex, 5);
      expect(AssistanceProfile.hearing.showBlindAssistance, isFalse);
      expect(AssistanceProfile.hearing.showEnvironmentalNavigation, isTrue);
      expect(AssistanceProfile.hearing.showWeatherSummary, isFalse);
      expect(AssistanceProfile.hearing.autoVoiceNavigationByDefault, isFalse);
      expect(AssistanceProfile.hearing.showLiveCaptions, isTrue);
      expect(AssistanceProfile.hearing.showTextToSign, isTrue);
      expect(AssistanceProfile.hearing.showAacCommunication, isFalse);
      expect(
        AssistanceProfile.hearing.isRouteAllowed(AppRoutes.liveCaptions),
        isTrue,
      );
      expect(
        AssistanceProfile.hearing.isRouteAllowed(AppRoutes.textToSign),
        isTrue,
      );
      expect(
        AssistanceProfile.hearing.isRouteAllowed(AppRoutes.environmental),
        isTrue,
      );
      expect(
        AssistanceProfile.hearing.isRouteAllowed(AppRoutes.blindAssistance),
        isFalse,
      );
      expect(
        AssistanceProfile.hearing.isRouteAllowed(AppRoutes.quickPhrases),
        isFalse,
      );

      expect(
        AssistanceProfile.speech.visibleTabIndices,
        equals(const <int>[4, 1, 3]),
      );
      expect(AssistanceProfile.speech.defaultCanonicalTabIndex, 4);
      expect(AssistanceProfile.speech.showBlindAssistance, isFalse);
      expect(AssistanceProfile.speech.showEnvironmentalNavigation, isFalse);
      expect(AssistanceProfile.speech.showWeatherSummary, isFalse);
      expect(AssistanceProfile.speech.autoVoiceNavigationByDefault, isFalse);
      expect(AssistanceProfile.speech.showLiveCaptions, isFalse);
      expect(AssistanceProfile.speech.showTextToSign, isTrue);
      expect(AssistanceProfile.speech.showAacCommunication, isTrue);
      expect(
        AssistanceProfile.speech.isRouteAllowed(AppRoutes.quickPhrases),
        isTrue,
      );
      expect(
        AssistanceProfile.speech.isRouteAllowed(AppRoutes.textToSign),
        isTrue,
      );
      expect(
        AssistanceProfile.speech.isRouteAllowed(AppRoutes.liveCaptions),
        isFalse,
      );
      expect(
        AssistanceProfile.speech.isRouteAllowed(AppRoutes.blindAssistance),
        isFalse,
      );
      expect(
        AssistanceProfile.speech.isRouteAllowed(AppRoutes.environmental),
        isFalse,
      );
    });
  });

  group('Profile selection copy', () {
    testWidgets('replaces all-modules claim with focused workspace message', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: AssistanceProfileSelectionScreen(onContinue: (_) {})),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Every profile retains full access'),
        findsNothing,
      );
      expect(
        find.text(
          'Choose the assistance that best suits your needs. Your workspace '
          'will display tools designed for your selected profile. You can '
          'switch profiles anytime in settings.',
        ),
        findsOneWidget,
      );
    });
  });

  group('Visual Assistance dashboard', () {
    for (final width in const <double>[1440, 1280, 900, 390]) {
      testWidgets('renders 3-zone header & filters nav at width $width', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final deps = createDeps();
        addTearDown(deps.dispose);

        await tester.pumpWidget(
          SamanvayaHomeShell(
            dependencies: deps,
            activeProfile: AssistanceProfile.visual,
            onSwitchProfile: () {},
            blindAssistanceBuilder: (_) =>
                const Center(child: Text('VISUAL_CAMERA_OCR_MARKER')),
            liveCaptionsBuilder: (_) =>
                const Center(child: Text('LIVE_CAPTIONS_MARKER')),
            textToSignBuilder: (_) =>
                const Center(child: Text('TEXT_TO_SIGN_MARKER')),
            quickPhrasesBuilder: (_) =>
                const Center(child: Text('AAC_BOARD_MARKER')),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('VISUAL_CAMERA_OCR_MARKER'), findsOneWidget);
        expect(find.text('LIVE_CAPTIONS_MARKER'), findsNothing);
        expect(find.text('TEXT_TO_SIGN_MARKER'), findsNothing);
        expect(find.text('AAC_BOARD_MARKER'), findsNothing);
        expect(find.text('SAMANVAYA'), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
        expect(
          find.byKey(const Key('shell_switch_profile_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('shell_profile_button')), findsOneWidget);

        if (width >= 720) {
          final topNavItems = find.byKey(const Key('shell_top_nav_items'));
          expect(find.byKey(const Key('shell_top_nav_bar')), findsOneWidget);
          expect(
            find.descendant(of: topNavItems, matching: find.byType(Tooltip)),
            findsNWidgets(3),
          );
          expect(find.text('Visual Assistance'), findsWidgets);
          expect(find.text('Environment & GPS'), findsWidgets);
          expect(find.text('Accessibility'), findsWidgets);
        } else {
          final bottomNav = find.byKey(const Key('shell_mobile_bottom_nav'));
          expect(bottomNav, findsOneWidget);
          expect(
            find.descendant(of: bottomNav, matching: find.byType(Text)),
            findsNothing,
          );
          expect(
            find.descendant(of: bottomNav, matching: find.byType(Tooltip)),
            findsNWidgets(3),
          );
          expect(
            find.byKey(const Key('shell_mobile_header')),
            findsOneWidget,
          );
        }

        expect(find.text('Live Captions'), findsNothing);
        expect(find.text('Text-to-Sign'), findsNothing);
        expect(find.text('AAC Communication'), findsNothing);

        final accBtn = find.byTooltip('Accessibility').first;
        await tester.ensureVisible(accBtn);
        await tester.tap(accBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('shell_open_quick_phrases_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hub_open_aac_board_button')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('home_open_environmental_button')),
          findsOneWidget,
        );
      });
    }

    testWidgets('blocks direct navigation to hidden Sign and AAC routes', (
      tester,
    ) async {
      final deps = createDeps();
      addTearDown(deps.dispose);

      await tester.pumpWidget(
        SamanvayaHomeShell(
          dependencies: deps,
          activeProfile: AssistanceProfile.visual,
          onSwitchProfile: () {},
          blindAssistanceBuilder: (_) =>
              const Center(child: Text('VISUAL_HOME')),
          liveCaptionsBuilder: (_) =>
              const Center(child: Text('HIDDEN_CAPTIONS_ROUTE')),
          quickPhrasesBuilder: (_) =>
              const Center(child: Text('HIDDEN_AAC_ROUTE')),
        ),
      );
      await tester.pumpAndSettle();

      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      nav.pushNamed(AppRoutes.liveCaptions);
      await tester.pumpAndSettle();
      expect(find.text('HIDDEN_CAPTIONS_ROUTE'), findsNothing);
      expect(
        find.byKey(const Key('profile_route_redirect_card')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('profile_redirect_home_button')));
      await tester.pumpAndSettle();
      expect(find.text('VISUAL_HOME'), findsOneWidget);

      nav.pushNamed(AppRoutes.quickPhrases);
      await tester.pumpAndSettle();
      expect(find.text('HIDDEN_AAC_ROUTE'), findsNothing);
      expect(
        find.byKey(const Key('profile_route_redirect_card')),
        findsOneWidget,
      );
    });
  });

  group('Hearing Assistance separate communication workspaces', () {
    testWidgets(
      'separates Live Captions & Text-to-Sign into independent pages with 4 top-bar items',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final deps = createDeps();
        addTearDown(deps.dispose);
        final mockStt = MockSpeechToTextService(
          sampleScript: const [(text: 'Hello', isFinal: false)],
          stepDelay: const Duration(seconds: 5),
        );
        addTearDown(mockStt.dispose);
        final mockAvatar = MockSignAvatarService();
        addTearDown(mockAvatar.dispose);

        await tester.pumpWidget(
          SamanvayaHomeShell(
            dependencies: deps,
            activeProfile: AssistanceProfile.hearing,
            onSwitchProfile: () {},
            blindAssistanceBuilder: (_) =>
                const Center(child: Text('HIDDEN_BLIND_MARKER')),
            liveCaptionsBuilder: (_) => SignCommunicationScreen(
              workspaceMode: SignWorkspaceMode.liveCaptionsOnly,
              speechToTextService: mockStt,
            ),
            textToSignBuilder: (_) => SignCommunicationScreen(
              workspaceMode: SignWorkspaceMode.textToSignOnly,
              signAvatarService: mockAvatar,
            ),
            quickPhrasesBuilder: (_) =>
                const Center(child: Text('HIDDEN_AAC_MARKER')),
          ),
        );
        await tester.pumpAndSettle();

        // Unified branding + 4 independent navigation destinations.
        expect(find.text('SAMANVAYA'), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const Key('shell_top_nav_items')),
            matching: find.byType(Tooltip),
          ),
          findsNWidgets(4),
        );
        expect(find.text('Live Captions'), findsWidgets);
        expect(find.text('Text-to-Sign'), findsWidgets);
        expect(find.text('Visual Navigation'), findsWidgets);
        expect(find.text('Accessibility'), findsWidgets);

        // Page 1 — Live Captions opens by default with NO avatar/signing stage.
        expect(
          find.text('Understand conversations and respond with confidence.'),
          findsOneWidget,
        );
        expect(find.byType(LiveCaptionsPanel), findsOneWidget);
        expect(find.byType(TextToSignPanel), findsNothing);
        expect(find.text('HIDDEN_BLIND_MARKER'), findsNothing);
        expect(find.text('HIDDEN_AAC_MARKER'), findsNothing);

        // Start listening, then navigate away to Text-to-Sign — mic must stop!
        await tester.tap(find.text('Start Listening'));
        await tester.pump(const Duration(milliseconds: 50));
        expect(mockStt.isListening.value, isTrue);

        await tester.tap(find.byTooltip('Text-to-Sign').first);
        await tester.pumpAndSettle();
        expect(mockStt.isListening.value, isFalse);

        // Page 2 — Text-to-Sign shows avatar & drafts, NO captions/transcript/reply.
        expect(
          find.text(
            'Explore sign communication through an interactive 3D avatar.',
          ),
          findsOneWidget,
        );
        expect(find.byType(TextToSignPanel), findsOneWidget);
        expect(find.byType(LiveCaptionsPanel), findsNothing);
        expect(find.text('Typed Reply (Text-to-Speech)'), findsNothing);
        expect(find.text('Start Listening'), findsNothing);

        // Two-column studio controls & honest licensing disclosure visible.
        expect(find.text('Translate to Sign'), findsOneWidget);
        expect(find.text('Clear'), findsOneWidget);
        expect(find.text('Clips Pending License'), findsOneWidget);

        // Verify all 4 pending-review drafts retain the exact unvalidated label.
        final drafts = PendingReviewDrafts.all;
        expect(
          drafts.map((d) => d.gloss),
          containsAll(const <String>[
            'HELLO',
            'THANK_YOU',
            'GOOD_MORNING',
            'GOOD_NIGHT',
          ]),
        );
        for (final draft in drafts) {
          expect(
            draft.reviewBannerLabel,
            'Pending ISL Review – Not Validated',
          );
        }

        // Open Visual Navigation — muted by default, global audioAlertsEnabled intact.
        await tester.tap(find.byTooltip('Visual Navigation').first);
        await tester.pumpAndSettle();
        expect(find.byType(EnvironmentalScreen), findsOneWidget);
        expect(
          find.byKey(const Key('gps_visual_navigation_note')),
          findsOneWidget,
        );
        expect(find.textContaining('Open-Meteo'), findsNothing);
        expect(
          deps.preferencesService.state.value.current.audioAlertsEnabled,
          isTrue,
        );
      },
    );
  });

  group('Speech Assistance dashboard', () {
    testWidgets(
      'opens AAC by default, shares Text-to-Sign ONLY (no Live Captions), hides blind/env',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final deps = createDeps();
        addTearDown(deps.dispose);
        final mockAvatar = MockSignAvatarService();
        addTearDown(mockAvatar.dispose);

        await tester.pumpWidget(
          SamanvayaHomeShell(
            dependencies: deps,
            activeProfile: AssistanceProfile.speech,
            onSwitchProfile: () {},
            blindAssistanceBuilder: (_) =>
                const Center(child: Text('HIDDEN_BLIND_MARKER')),
            environmentalBuilder: (_) =>
                const Center(child: Text('HIDDEN_ENV_MARKER')),
            liveCaptionsBuilder: (_) =>
                const Center(child: Text('HIDDEN_CAPTIONS_MARKER')),
            textToSignBuilder: (_) => SignCommunicationScreen(
              workspaceMode: SignWorkspaceMode.textToSignOnly,
              signAvatarService: mockAvatar,
            ),
            quickPhrasesBuilder: (_) =>
                const Center(child: Text('SPEECH_AAC_BOARD_MARKER')),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('SPEECH_AAC_BOARD_MARKER'), findsOneWidget);
        expect(find.text('HIDDEN_BLIND_MARKER'), findsNothing);
        expect(find.text('HIDDEN_ENV_MARKER'), findsNothing);
        expect(find.text('HIDDEN_CAPTIONS_MARKER'), findsNothing);
        expect(find.byType(NavigationRail), findsNothing);
        expect(
          find.descendant(
            of: find.byKey(const Key('shell_top_nav_items')),
            matching: find.byType(Tooltip),
          ),
          findsNWidgets(3),
        );
        expect(find.text('AAC Communication'), findsWidgets);
        expect(find.text('Text-to-Sign'), findsWidgets);
        expect(find.text('Accessibility'), findsWidgets);
        expect(find.text('Live Captions'), findsNothing);
        expect(find.text('Environment & GPS'), findsNothing);
        expect(find.text('Visual Navigation'), findsNothing);

        await tester.tap(find.byTooltip('Text-to-Sign').first);
        await tester.pumpAndSettle();
        expect(find.byType(TextToSignPanel), findsOneWidget);
        expect(find.byType(LiveCaptionsPanel), findsNothing);

        // Hidden /live-captions and /environmental routes safely redirect.
        final nav = tester.state<NavigatorState>(find.byType(Navigator));
        nav.pushNamed(AppRoutes.liveCaptions);
        await tester.pumpAndSettle();
        expect(find.text('HIDDEN_CAPTIONS_MARKER'), findsNothing);
        expect(
          find.byKey(const Key('profile_route_redirect_card')),
          findsOneWidget,
        );
      },
    );
  });

  group('Profile switching preserves auth session and saved data', () {
    testWidgets(
      'switching profiles rebuilds nav, stops speech, and avoids duplicate auth sessions',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final speech = MockSpeechCoordinator();
        final deps = AppDependencies.mock(speechCoordinator: speech);
        addTearDown(deps.dispose);

        await deps.quickPhraseService.add(
          const QuickPhraseDraft(
            label: 'Water please',
            phraseText: 'Could I have a glass of water please?',
            category: 'needs',
          ),
        );
        final savedPrefs = deps.preferencesService.state.value.current;
        await deps.preferencesService.update(
          savedPrefs.copyWith(textScale: 1.25),
        );

        var authCalls = 0;
        final anonAuth = AnonymousAuthService(
          isMockMode: false,
          isAuthenticated: () => authCalls > 0,
          performLogin: () async {
            authCalls++;
            return const AnonymousAuthResult.authenticated();
          },
        );
        final profileController = AssistanceProfileController(
          store: _InMemoryStore(),
        );
        addTearDown(profileController.dispose);

        await tester.pumpWidget(
          SamanvayaApp(
            dependencies: deps,
            profileController: profileController,
            anonymousAuthService: anonAuth,
            showIntro: false,
            signAvatarServiceFactory: (_) => MockSignAvatarService(),
          ),
        );
        await tester.pumpAndSettle();

        final getStarted = find.byKey(const Key('landing_get_started_button'));
        expect(getStarted, findsOneWidget);
        await tester.ensureVisible(getStarted);
        await tester.tap(getStarted);
        await tester.pumpAndSettle();

        final visualCard = find.byKey(const Key('profile_card_visual'));
        await tester.ensureVisible(visualCard);
        await tester.tap(visualCard);
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('profile_continue_button')),
        );
        await tester.tap(find.byKey(const Key('profile_continue_button')));
        await tester.pumpAndSettle();

        expect(authCalls, 1);
        expect(profileController.profile, AssistanceProfile.visual);
        expect(find.text('Visual Assistance'), findsWidgets);

        await tester.tap(find.byKey(const Key('shell_switch_profile_button')));
        await tester.pumpAndSettle();
        final speechCard = find.byKey(const Key('profile_card_speech'));
        await tester.ensureVisible(speechCard);
        await tester.tap(speechCard);
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('profile_continue_button')),
        );
        await tester.tap(find.byKey(const Key('profile_continue_button')));
        await tester.pumpAndSettle();

        expect(authCalls, 1);
        expect(profileController.profile, AssistanceProfile.speech);
        expect(find.text('AAC Communication'), findsWidgets);
        expect(find.text('Text-to-Sign'), findsWidgets);
        expect(find.text('Live Captions'), findsNothing);
        expect(
          deps.quickPhraseService.phrases.value.any(
            (p) => p.label == 'Water please',
          ),
          isTrue,
        );
        expect(deps.preferencesService.state.value.current.textScale, 1.25);

        await tester.tap(find.byKey(const Key('shell_switch_profile_button')));
        await tester.pumpAndSettle();
        final hearingCard = find.byKey(const Key('profile_card_hearing'));
        await tester.ensureVisible(hearingCard);
        await tester.tap(hearingCard);
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('profile_continue_button')),
        );
        await tester.tap(find.byKey(const Key('profile_continue_button')));
        await tester.pumpAndSettle();

        expect(authCalls, 1);
        expect(profileController.profile, AssistanceProfile.hearing);
        expect(find.text('Live Captions'), findsWidgets);
        expect(find.text('Text-to-Sign'), findsWidgets);
        expect(find.text('Visual Navigation'), findsWidgets);
        expect(
          deps.quickPhraseService.phrases.value.any(
            (p) => p.label == 'Water please',
          ),
          isTrue,
        );
        expect(deps.preferencesService.state.value.current.textScale, 1.25);
        expect(speech.stoppedOwners, contains(SpeechOwner.aacCommunication));
      },
    );
  });
}
