// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/models/assistance_profile.dart';
import 'package:samanvaya/core/services/assistance_profile_store.dart';
import 'package:samanvaya/core/services/local_key_value_store.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/quick_phrase_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/features/sign_communication/services/mock_sign_avatar_service.dart';
import 'package:samanvaya/main.dart';
import 'package:samanvaya/screens/landing_screen.dart';
import 'package:samanvaya/screens/profile_selection_screen.dart';
import 'package:samanvaya/shared/widgets/samanvaya_logo.dart';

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
  Widget wrap(
    Widget child, {
    bool highContrast = false,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: AppTheme.build(highContrast: highContrast, textScale: textScale),
      home: Builder(
        builder: (context) => AppTheme.applyAccessibilityMediaQuery(
          context: context,
          textScale: textScale,
          reduceMotion: true,
          child: child,
        ),
      ),
    );
  }

  group('AssistanceProfileController local persistence', () {
    test('saves, restores, and clears profile locally only', () async {
      final store = _InMemoryStore();
      final controller = AssistanceProfileController(store: store);
      addTearDown(controller.dispose);

      expect(await controller.load(), isNull);
      expect(controller.hasProfile, isFalse);

      await controller.selectProfile(AssistanceProfile.hearing);
      expect(controller.profile, AssistanceProfile.hearing);

      // Fresh controller restores persisted choice.
      final restored = AssistanceProfileController(store: store);
      addTearDown(restored.dispose);
      expect(await restored.load(), AssistanceProfile.hearing);

      await restored.clearProfile();
      expect(await restored.load(), isNull);
    });
  });

  group('SamanvayaLandingScreen', () {
    testWidgets(
      'displays branding, tagline, supporting text, Get Started, and handles responsive high contrast',
      (tester) async {
        var started = 0;
        var signInTapped = 0;

        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          wrap(
            SamanvayaLandingScreen(
              onGetStarted: () => started++,
              onSignInRequested: () => signInTapped++,
            ),
            highContrast: true,
            textScale: 1.8,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SamanvayaLogo), findsWidgets);
        expect(find.text('SAMANVAYA'), findsWidgets);
        expect(
          find.text('A World Without Barriers.\nA Future for Everyone.'),
          findsOneWidget,
        );
        expect(find.text('A world without barriers.'), findsOneWidget);
        expect(
          find.text('Different abilities. Equal possibilities.'),
          findsOneWidget,
        );
        expect(find.text('Visual Assistance'), findsOneWidget);
        expect(find.text('Hearing Assistance'), findsOneWidget);
        expect(find.text('Speech Assistance'), findsOneWidget);
        expect(find.text('Environmental Assistance'), findsOneWidget);
        expect(
          find.byKey(const Key('landing_explore_features_button')),
          findsOneWidget,
        );
        expect(find.text('Choose your experience.'), findsOneWidget);
        expect(find.text('Personalize your assistance.'), findsOneWidget);
        expect(
          find.text('Use a focused workspace.'),
          findsOneWidget,
        );

        final getStarted = find.byKey(const Key('landing_get_started_button'));
        expect(tester.getSize(getStarted).height, greaterThanOrEqualTo(48));
        await tester.ensureVisible(getStarted);
        await tester.tap(getStarted);
        expect(started, 1);

        final signIn = find.byKey(const Key('landing_sign_in_button'));
        await tester.ensureVisible(signIn);
        await tester.tap(signIn);
        expect(signInTapped, 1);

        // Verify responsive rendering across all 6 target viewports without overflow.
        for (final size in const <Size>[
          Size(1920, 1080),
          Size(1440, 900),
          Size(1280, 800),
          Size(900, 900),
          Size(390, 844),
          Size(360, 800),
        ]) {
          tester.view.physicalSize = size;
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('AssistanceProfileSelectionScreen', () {
    testWidgets(
      'renders three accessible cards, enforces selection, and reads options aloud',
      (tester) async {
        final coordinator = MockSpeechCoordinator();
        addTearDown(coordinator.dispose);
        AssistanceProfile? chosen;

        await tester.pumpWidget(
          wrap(
            AssistanceProfileSelectionScreen(
              speechCoordinator: coordinator,
              onContinue: (profile) => chosen = profile,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final continueBtn = find.byKey(const Key('profile_continue_button'));
        expect(tester.widget<FilledButton>(continueBtn).onPressed, isNull);

        expect(
          find.text('For blind and visually impaired users.'),
          findsOneWidget,
        );
        expect(
          find.text('For deaf and hard of hearing users.'),
          findsOneWidget,
        );
        expect(
          find.text('For non-speaking and speech impaired users.'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('profile_read_guidance_button')));
        await tester.pumpAndSettle();
        expect(coordinator.spokenRequests.length, 1);
        expect(coordinator.spokenRequests.single.owner, SpeechOwner.system);
        expect(
          coordinator.spokenRequests.single.priority,
          SpeechPriority.explicit,
        );

        final visualCard = find.byKey(const Key('profile_card_visual'));
        await tester.ensureVisible(visualCard);
        await tester.tap(visualCard);
        await tester.pumpAndSettle();

        expect(find.text('Selected'), findsOneWidget);
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        expect(chosen, AssistanceProfile.visual);
      },
    );
  });

  group('SamanvayaApp OTP-free onboarding & personalized dashboard', () {
    testWidgets(
      'flows landing -> profile selection -> personalized dashboard and switches profile without losing phrases',
      (tester) async {
        final store = _InMemoryStore();
        final profileController = AssistanceProfileController(store: store);
        final deps = AppDependencies.mock();
        await deps.preferencesService.load();
        await deps.quickPhraseService.load();
        await deps.quickPhraseService.add(
          const QuickPhraseDraft(
            label: 'Keep me',
            phraseText: 'Switching profile must preserve data.',
            category: 'general',
          ),
        );
        final initialPhraseCount = deps.quickPhraseService.phrases.value.length;

        addTearDown(profileController.dispose);
        addTearDown(deps.dispose);

        await tester.pumpWidget(
          SamanvayaApp(
            dependencies: deps,
            profileController: profileController,
            signAvatarServiceFactory: (_) => MockSignAvatarService(
              stepDurationOverride: Duration.zero,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Starts on landing page (no email/OTP forced).
        expect(find.text('A world without barriers.'), findsWidgets);
        await tester.ensureVisible(
          find.byKey(const Key('landing_get_started_button')),
        );
        await tester.tap(find.byKey(const Key('landing_get_started_button')));
        await tester.pumpAndSettle();

        // Select Speech Assistance -> opens Accessibility tab first.
        final speechCard = find.byKey(const Key('profile_card_speech'));
        await tester.ensureVisible(speechCard);
        await tester.tap(speechCard);
        await tester.pumpAndSettle();
        final continueBtn = find.byKey(const Key('profile_continue_button'));
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(profileController.profile, AssistanceProfile.speech);
        expect(
          find.byKey(const Key('shell_top_nav_bar')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('shell_active_profile_banner')),
          findsNothing,
        );
        expect(find.byTooltip('AAC Communication'), findsOneWidget);

        // Switch profile -> Hearing Assistance without losing saved phrases.
        await tester.tap(find.byKey(const Key('shell_switch_profile_button')));
        await tester.pumpAndSettle();
        final hearingCard = find.byKey(const Key('profile_card_hearing'));
        await tester.ensureVisible(hearingCard);
        await tester.tap(hearingCard);
        await tester.pumpAndSettle();
        final continue2 = find.byKey(const Key('profile_continue_button'));
        await tester.ensureVisible(continue2);
        await tester.tap(continue2);
        await tester.pumpAndSettle();

        expect(profileController.profile, AssistanceProfile.hearing);
        expect(find.byTooltip('Live Captions'), findsOneWidget);
        expect(
          deps.quickPhraseService.phrases.value.length,
          initialPhraseCount,
        );
      },
    );

    testWidgets(
      'Get Started opens profile selection cleanly on desktop widths (>= 900px) with zero layout errors',
      (tester) async {
        for (final size in const <Size>[
          Size(900, 800),
          Size(1280, 800),
          Size(1440, 900),
        ]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final store = _InMemoryStore();
          final profileController = AssistanceProfileController(store: store);
          final deps = AppDependencies.mock();
          await deps.preferencesService.load();
          await deps.quickPhraseService.load();

          await tester.pumpWidget(
            SamanvayaApp(
              key: ValueKey<Size>(size),
              dependencies: deps,
              profileController: profileController,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('A world without barriers.'), findsWidgets);
          await tester.ensureVisible(
            find.byKey(const Key('landing_get_started_button')),
          );
          await tester.tap(find.byKey(const Key('landing_get_started_button')));
          await tester.pumpAndSettle();

          // Must render all 3 cards side-by-side without unbounded-height crash.
          expect(tester.takeException(), isNull);
          expect(
            find.text('Choose your accessibility profile'),
            findsOneWidget,
          );
          expect(find.byKey(const Key('profile_card_visual')), findsOneWidget);
          expect(find.byKey(const Key('profile_card_hearing')), findsOneWidget);
          expect(find.byKey(const Key('profile_card_speech')), findsOneWidget);

          // Test Listen to options and selecting all three cards.
          await tester.tap(
            find.byKey(const Key('profile_read_guidance_button')),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('profile_card_hearing')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('profile_card_speech')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('profile_card_visual')));
          await tester.pumpAndSettle();
          await tester.ensureVisible(
            find.byKey(const Key('profile_continue_button')),
          );
          await tester.tap(find.byKey(const Key('profile_continue_button')));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(profileController.profile, AssistanceProfile.visual);
          expect(
            find.byKey(const Key('shell_top_nav_bar')),
            findsOneWidget,
          );
          expect(find.byType(NavigationRail), findsNothing);
          expect(
            find.byKey(const Key('shell_active_profile_banner')),
            findsNothing,
          );

          // Switching profile on desktop also renders cleanly.
          await tester.tap(
            find.byKey(const Key('shell_switch_profile_button')),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(
            find.text('Choose your accessibility profile'),
            findsOneWidget,
          );

          profileController.dispose();
          deps.dispose();
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      'reloading with saved profile always starts on landing and grants access to all three personalized dashboards',
      (tester) async {
        final store = _InMemoryStore();
        final deps = AppDependencies.mock();
        await deps.preferencesService.load();
        await deps.quickPhraseService.load();
        addTearDown(deps.dispose);

        for (final profile in AssistanceProfile.values) {
          final profileController = AssistanceProfileController(store: store);
          await profileController.load();

          await tester.pumpWidget(
            SamanvayaApp(
              key: ValueKey<String>('reload-${profile.name}'),
              dependencies: deps,
              profileController: profileController,
              signAvatarServiceFactory: (_) =>
                  MockSignAvatarService(stepDurationOverride: Duration.zero),
            ),
          );
          await tester.pumpAndSettle();

          // Every launch/reload starts on landing regardless of saved profile.
          expect(find.text('A world without barriers.'), findsWidgets);
          await tester.ensureVisible(
            find.byKey(const Key('landing_get_started_button')),
          );
          await tester.tap(find.byKey(const Key('landing_get_started_button')));
          await tester.pumpAndSettle();

          // Select each profile and verify its personalized dashboard opens.
          final card = find.byKey(Key('profile_card_${profile.name}'));
          await tester.ensureVisible(card);
          await tester.tap(card);
          await tester.pumpAndSettle();
          final continueBtn = find.byKey(const Key('profile_continue_button'));
          await tester.ensureVisible(continueBtn);
          await tester.tap(continueBtn);
          await tester.pumpAndSettle();

          expect(profileController.profile, profile);
          expect(
            find.byKey(const Key('shell_top_nav_bar')),
            findsOneWidget,
          );
          expect(
            find.byKey(const Key('shell_active_profile_banner')),
            findsNothing,
          );
          expect(
            find.byTooltip(
              profile.navTooltipForTab(profile.defaultCanonicalTabIndex),
            ),
            findsOneWidget,
          );

          profileController.dispose();
        }
      },
    );
  });
}
