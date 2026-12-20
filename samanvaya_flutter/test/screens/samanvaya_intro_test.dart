// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/models/assistance_profile.dart';
import 'package:samanvaya/core/services/anonymous_auth_service.dart';
import 'package:samanvaya/core/services/assistance_profile_store.dart';
import 'package:samanvaya/core/services/local_key_value_store.dart';
import 'package:samanvaya/features/sign_communication/services/mock_sign_avatar_service.dart';
import 'package:samanvaya/main.dart';
import 'package:samanvaya/shared/widgets/samanvaya_intro_overlay.dart';

class _InMemoryStore implements LocalKeyValueStore {
  final Map<String, String> _data = <String, String>{};

  @override
  Future<String?> readString(String key) async => _data[key];

  @override
  Future<void> remove(String key) async => _data.remove(key);

  @override
  Future<void> writeString(String key, String value) async =>
      _data[key] = value;
}

void main() {
  group('SamanvayaIntroOverlay', () {
    testWidgets(
      'plays all four scenes across 4.8 seconds, renders Skip Intro and taglines, and completes cleanly',
      (tester) async {
        var completions = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: SamanvayaIntroOverlay(
              onComplete: () => completions++,
            ),
          ),
        );

        // Scene 1 (0.4 s) — Skip Intro immediately available.
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byKey(const Key('intro_skip_button')), findsOneWidget);
        expect(completions, 0);
        expect(tester.takeException(), isNull);

        // Scene 2 (2.0 s) — brand formation / wordmark tracing.
        await tester.pump(const Duration(milliseconds: 1600));
        expect(completions, 0);
        expect(tester.takeException(), isNull);

        // Scene 3 (3.6 s) — solid brand reveal and both taglines visible.
        await tester.pump(const Duration(milliseconds: 1600));
        expect(find.text('A world without barriers.'), findsOneWidget);
        expect(
          find.text('Different abilities. Equal possibilities.'),
          findsOneWidget,
        );
        expect(completions, 0);
        expect(tester.takeException(), isNull);

        // Scene 4 completion (4.8 s+).
        await tester.pump(const Duration(milliseconds: 1400));
        await tester.pumpAndSettle();
        expect(completions, 1);
      },
    );

    testWidgets(
      'Skip Intro dismisses immediately without waiting for full animation',
      (tester) async {
        var completions = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: SamanvayaIntroOverlay(
              onComplete: () => completions++,
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 100));
        expect(completions, 0);

        await tester.tap(find.byKey(const Key('intro_skip_button')));
        await tester.pump();
        expect(completions, 1);
      },
    );

    testWidgets(
      'respects OS and app reduced-motion settings with brief static reveal',
      (tester) async {
        var completions = 0;

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              home: SamanvayaIntroOverlay(
                onComplete: () => completions++,
              ),
            ),
          ),
        );

        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('A world without barriers.'), findsOneWidget);
        expect(
          find.text('Different abilities. Equal possibilities.'),
          findsOneWidget,
        );

        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();
        expect(completions, 1);
      },
    );

    testWidgets(
      'renders cleanly across mobile, tablet, and desktop widths and high contrast',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1.0;

        for (final size in const <Size>[
          Size(360, 780),
          Size(768, 1024),
          Size(1440, 900),
        ]) {
          tester.view.physicalSize = size;
          var done = false;
          await tester.pumpWidget(
            MaterialApp(
              home: SamanvayaIntroOverlay(
                highContrast: true,
                onComplete: () => done = true,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 2200));
          expect(tester.takeException(), isNull);
          expect(done, isFalse);
          await tester.pumpWidget(const SizedBox.shrink());
        }
      },
    );
  });

  group('SamanvayaApp startup intro integration', () {
    testWidgets(
      'shows intro on fresh launch and reload, reuses existing session, and never replays during profile switching',
      (tester) async {
        final store = _InMemoryStore();
        final profileController = AssistanceProfileController(store: store);
        await profileController.selectProfile(AssistanceProfile.visual);
        final deps = AppDependencies.mock();
        await deps.preferencesService.load();
        await deps.quickPhraseService.load();

        var loginCalls = 0;
        final auth = AnonymousAuthService(
          isMockMode: false,
          isAuthenticated: () => true,
          performLogin: () async {
            loginCalls++;
            return const AnonymousAuthResult.authenticated();
          },
        );

        addTearDown(profileController.dispose);
        addTearDown(deps.dispose);

        await tester.pumpWidget(
          SamanvayaApp(
            key: const ValueKey<String>('fresh-launch'),
            dependencies: deps,
            profileController: profileController,
            anonymousAuthService: auth,
            signAvatarServiceFactory: (_) =>
                MockSignAvatarService(stepDurationOverride: Duration.zero),
          ),
        );
        await tester.pump();

        // Intro appears even for returning authenticated user with saved profile.
        expect(find.byType(SamanvayaIntroOverlay), findsOneWidget);
        expect(find.byKey(const Key('intro_skip_button')), findsOneWidget);

        // Skip immediately reveals landing page and Get Started.
        await tester.tap(find.byKey(const Key('intro_skip_button')));
        await tester.pumpAndSettle();

        expect(find.byType(SamanvayaIntroOverlay), findsNothing);
        expect(
          find.byKey(const Key('landing_get_started_button')),
          findsOneWidget,
        );

        // Get Started -> Profile Selection -> Continue (reuses session).
        await tester.ensureVisible(
          find.byKey(const Key('landing_get_started_button')),
        );
        await tester.tap(find.byKey(const Key('landing_get_started_button')));
        await tester.pumpAndSettle();
        final continueBtn = find.byKey(const Key('profile_continue_button'));
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(loginCalls, 0);
        expect(
          find.byKey(const Key('shell_top_nav_bar')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('shell_active_profile_banner')),
          findsNothing,
        );
        expect(find.byType(SamanvayaIntroOverlay), findsNothing);

        // Switching profiles must NEVER replay the intro.
        await tester.tap(find.byKey(const Key('shell_switch_profile_button')));
        await tester.pumpAndSettle();
        expect(find.byType(SamanvayaIntroOverlay), findsNothing);

        final hearingCard = find.byKey(const Key('profile_card_hearing'));
        await tester.ensureVisible(hearingCard);
        await tester.tap(hearingCard);
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('profile_continue_button')),
        );
        await tester.tap(find.byKey(const Key('profile_continue_button')));
        await tester.pumpAndSettle();
        expect(find.byType(SamanvayaIntroOverlay), findsNothing);
        expect(find.byTooltip('Live Captions'), findsOneWidget);

        // Simulate browser reload -> intro plays again cleanly.
        await tester.pumpWidget(
          SamanvayaApp(
            key: const ValueKey<String>('browser-reload'),
            dependencies: deps,
            profileController: profileController,
            anonymousAuthService: auth,
          ),
        );
        await tester.pump();
        expect(find.byType(SamanvayaIntroOverlay), findsOneWidget);
        expect(loginCalls, 0);
      },
    );
  });
}
