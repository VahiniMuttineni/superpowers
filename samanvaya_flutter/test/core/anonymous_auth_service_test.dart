import 'dart:async';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/models/assistance_profile.dart';
import 'package:samanvaya/core/services/anonymous_auth_service.dart';
import 'package:samanvaya/core/services/assistance_profile_store.dart';
import 'package:samanvaya/core/services/local_key_value_store.dart';
import 'package:samanvaya/core/services/quick_phrase_service.dart';
import 'package:samanvaya/main.dart';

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
  group('AnonymousAuthService', () {
    test('skips server login in explicit mock mode', () async {
      var calls = 0;
      final service = AnonymousAuthService(
        isMockMode: true,
        isAuthenticated: () => false,
        performLogin: () async {
          calls++;
          return const AnonymousAuthResult.authenticated();
        },
      );

      final result = await service.ensureSession();
      expect(result.status, AnonymousAuthStatus.skippedMock);
      expect(result.isSuccess, isTrue);
      expect(calls, 0);
    });

    test(
      'reuses existing authenticated session without duplicate login',
      () async {
        var calls = 0;
        final service = AnonymousAuthService(
          isMockMode: false,
          isAuthenticated: () => true,
          performLogin: () async {
            calls++;
            return const AnonymousAuthResult.authenticated();
          },
        );

        final result = await service.ensureSession();
        expect(result.status, AnonymousAuthStatus.reusedExisting);
        expect(result.isSuccess, isTrue);
        expect(calls, 0);
      },
    );

    test(
      'waits for session restore validation before deciding to create anonymous account',
      () async {
        final restoreCompleter = Completer<void>();
        var authed = false;
        var calls = 0;
        final service = AnonymousAuthService(
          isMockMode: false,
          isAuthenticated: () => authed,
          waitForSessionRestore: () => restoreCompleter.future,
          performLogin: () async {
            calls++;
            authed = true;
            return const AnonymousAuthResult.authenticated();
          },
        );

        final pending = service.ensureSession();
        // Simulated restored session becomes authenticated before restore finishes.
        authed = true;
        restoreCompleter.complete();

        final result = await pending;
        expect(result.status, AnonymousAuthStatus.reusedExisting);
        expect(calls, 0);
      },
    );

    test(
      'deduplicates concurrent login attempts into a single backend call',
      () async {
        final loginCompleter = Completer<AnonymousAuthResult>();
        var calls = 0;
        var authed = false;
        final service = AnonymousAuthService(
          isMockMode: false,
          isAuthenticated: () => authed,
          performLogin: () {
            calls++;
            return loginCompleter.future;
          },
        );

        final futures = List<Future<AnonymousAuthResult>>.generate(
          5,
          (_) => service.ensureSession(),
        );
        expect(service.isBusy, isTrue);

        authed = true;
        loginCompleter.complete(const AnonymousAuthResult.authenticated());

        final results = await Future.wait(futures);
        expect(calls, 1);
        expect(service.isBusy, isFalse);
        expect(
          results.every((r) => r.status == AnonymousAuthStatus.authenticated),
          isTrue,
        );
      },
    );

    test('maps rate limit, timeout, and network errors honestly', () async {
      final rateLimited = AnonymousAuthService(
        isMockMode: false,
        isAuthenticated: () => false,
        performLogin: () async => const AnonymousAuthResult.rateLimited(),
      );
      final r1 = await rateLimited.ensureSession();
      expect(r1.status, AnonymousAuthStatus.rateLimited);
      expect(r1.isSuccess, isFalse);

      final timedOut = AnonymousAuthService(
        isMockMode: false,
        isAuthenticated: () => false,
        timeout: const Duration(milliseconds: 20),
        performLogin: () async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return const AnonymousAuthResult.authenticated();
        },
      );
      final r2 = await timedOut.ensureSession();
      expect(r2.status, AnonymousAuthStatus.networkError);
      expect(r2.isSuccess, isFalse);
      expect(r2.message, contains('timed out'));

      final throwing = AnonymousAuthService(
        isMockMode: false,
        isAuthenticated: () => false,
        performLogin: () async => throw Exception('connection refused'),
      );
      final r3 = await throwing.ensureSession();
      expect(r3.status, AnonymousAuthStatus.networkError);
      expect(r3.isSuccess, isFalse);
    });
  });

  group('SamanvayaApp OTP-free auth UX', () {
    testWidgets(
      'omits email/OTP from landing, creates anonymous session once, and never creates a new account when switching profiles',
      (tester) async {
        final store = _InMemoryStore();
        final profileController = AssistanceProfileController(store: store);
        final deps = AppDependencies.mock();
        await deps.preferencesService.load();
        await deps.quickPhraseService.load();
        await deps.quickPhraseService.add(
          const QuickPhraseDraft(
            label: 'Saved',
            phraseText: 'Must survive profile switch.',
            category: 'general',
          ),
        );
        final count = deps.quickPhraseService.phrases.value.length;

        var loginCalls = 0;
        var authed = false;
        final authService = AnonymousAuthService(
          isMockMode: false,
          isAuthenticated: () => authed,
          performLogin: () async {
            loginCalls++;
            authed = true;
            return const AnonymousAuthResult.authenticated();
          },
        );

        addTearDown(profileController.dispose);
        addTearDown(deps.dispose);

        await tester.pumpWidget(
          SamanvayaApp(
            dependencies: deps,
            profileController: profileController,
            anonymousAuthService: authService,
          ),
        );
        await tester.pumpAndSettle();

        // Landing screen has no email/OTP sign-in button in default onboarding.
        expect(find.byKey(const Key('landing_sign_in_button')), findsNothing);
        await tester.ensureVisible(
          find.byKey(const Key('landing_get_started_button')),
        );
        await tester.tap(find.byKey(const Key('landing_get_started_button')));
        await tester.pumpAndSettle();

        // Choose Visual Assistance -> establishes anonymous session once.
        final visualCard = find.byKey(const Key('profile_card_visual'));
        await tester.ensureVisible(visualCard);
        await tester.tap(visualCard);
        await tester.pumpAndSettle();
        final continueBtn = find.byKey(const Key('profile_continue_button'));
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(loginCalls, 1);
        expect(authed, isTrue);
        expect(profileController.profile, AssistanceProfile.visual);

        // Switching profiles must NOT call login again or lose saved phrases.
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

        expect(loginCalls, 1);
        expect(profileController.profile, AssistanceProfile.hearing);
        expect(deps.quickPhraseService.phrases.value.length, count);
      },
    );

    testWidgets(
      'shows accessible error with Retry and Continue local-only when backend is unavailable',
      (tester) async {
        final store = _InMemoryStore();
        final profileController = AssistanceProfileController(store: store);
        final deps = AppDependencies.mock();
        await deps.preferencesService.load();
        await deps.quickPhraseService.load();

        var attempts = 0;
        var shouldFail = true;
        final authService = AnonymousAuthService(
          isMockMode: false,
          isAuthenticated: () => false,
          performLogin: () async {
            attempts++;
            if (shouldFail) {
              return const AnonymousAuthResult.networkError();
            }
            return const AnonymousAuthResult.authenticated();
          },
        );

        addTearDown(profileController.dispose);
        addTearDown(deps.dispose);

        await tester.pumpWidget(
          SamanvayaApp(
            dependencies: deps,
            profileController: profileController,
            anonymousAuthService: authService,
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('landing_get_started_button')),
        );
        await tester.tap(find.byKey(const Key('landing_get_started_button')));
        await tester.pumpAndSettle();

        final speechCard = find.byKey(const Key('profile_card_speech'));
        await tester.ensureVisible(speechCard);
        await tester.tap(speechCard);
        await tester.pumpAndSettle();

        final continueBtn = find.byKey(const Key('profile_continue_button'));
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(attempts, 1);
        expect(
          find.byKey(const Key('profile_auth_error_banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('profile_retry_auth_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('profile_local_only_button')),
          findsOneWidget,
        );
        expect(profileController.hasProfile, isFalse);

        // Retry succeeds once backend recovers.
        shouldFail = false;
        await tester.ensureVisible(
          find.byKey(const Key('profile_retry_auth_button')),
        );
        await tester.tap(find.byKey(const Key('profile_retry_auth_button')));
        await tester.pumpAndSettle();

        expect(attempts, 2);
        expect(profileController.profile, AssistanceProfile.speech);
        expect(
          find.byKey(const Key('shell_top_nav_bar')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('shell_active_profile_banner')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'returning authenticated user with saved profile still sees landing page, keeps profile preselected, reuses session, and preserves preferences and phrases across reload',
      (tester) async {
        final store = _InMemoryStore();
        final profileController = AssistanceProfileController(store: store);
        await profileController.selectProfile(AssistanceProfile.hearing);
        final deps = AppDependencies.mock();
        await deps.preferencesService.load();
        await deps.preferencesService.update(
          deps.preferencesService.state.value.current.copyWith(
            highContrast: true,
          ),
        );
        await deps.quickPhraseService.load();
        await deps.quickPhraseService.add(
          const QuickPhraseDraft(
            label: 'Reload safe',
            phraseText: 'Must remain saved after launch and reload.',
            category: 'general',
          ),
        );
        final savedPhraseCount = deps.quickPhraseService.phrases.value.length;

        var loginCalls = 0;
        final authService = AnonymousAuthService(
          isMockMode: false,
          isAuthenticated: () => true,
          performLogin: () async {
            loginCalls++;
            return const AnonymousAuthResult.authenticated();
          },
        );

        addTearDown(profileController.dispose);
        addTearDown(deps.dispose);

        // First mount (simulating launch with already-saved profile + session).
        await tester.pumpWidget(
          SamanvayaApp(
            key: const ValueKey<String>('launch-1'),
            dependencies: deps,
            profileController: profileController,
            anonymousAuthService: authService,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('A world without barriers.'), findsWidgets);
        expect(
          find.byKey(const Key('shell_active_profile_banner')),
          findsNothing,
        );
        expect(loginCalls, 0);

        // Get Started opens profile selection with Hearing Assistance preselected.
        await tester.ensureVisible(
          find.byKey(const Key('landing_get_started_button')),
        );
        await tester.tap(find.byKey(const Key('landing_get_started_button')));
        await tester.pumpAndSettle();

        expect(find.text('Selected: Hearing Assistance'), findsOneWidget);
        expect(find.text('Selected'), findsOneWidget);

        // Continue reuses the existing authenticated session without creating a duplicate account.
        final continueBtn = find.byKey(const Key('profile_continue_button'));
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('shell_top_nav_bar')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('shell_active_profile_banner')),
          findsNothing,
        );
        expect(find.byTooltip('Live Captions'), findsOneWidget);
        expect(loginCalls, 0);
        expect(
          deps.preferencesService.state.value.current.highContrast,
          isTrue,
        );
        expect(deps.quickPhraseService.phrases.value.length, savedPhraseCount);

        // Simulate browser reload with persisted profile and restored auth session.
        final reloadedProfile = AssistanceProfileController(store: store);
        await reloadedProfile.load();
        addTearDown(reloadedProfile.dispose);

        await tester.pumpWidget(
          SamanvayaApp(
            key: const ValueKey<String>('launch-2-reload'),
            dependencies: deps,
            profileController: reloadedProfile,
            anonymousAuthService: authService,
          ),
        );
        await tester.pumpAndSettle();

        // Landing page must appear again on reload, with no data cleared.
        expect(find.text('A world without barriers.'), findsWidgets);
        expect(
          find.byKey(const Key('shell_active_profile_banner')),
          findsNothing,
        );
        expect(reloadedProfile.profile, AssistanceProfile.hearing);
        expect(loginCalls, 0);
        expect(
          deps.preferencesService.state.value.current.highContrast,
          isTrue,
        );
        expect(deps.quickPhraseService.phrases.value.length, savedPhraseCount);
      },
    );
  });
}
