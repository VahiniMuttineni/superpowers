import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/config/app_config.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/services/app_shell_contract.dart';
import 'package:samanvaya/core/services/flutter_tts_speech_coordinator.dart';
import 'package:samanvaya/core/services/local_key_value_store.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/serverpod_accessibility_profile_service.dart';
import 'package:samanvaya/core/services/serverpod_preferences_service.dart';
import 'package:samanvaya/core/services/serverpod_quick_phrase_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya_client/samanvaya_client.dart' as sp;
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

class _InMemoryAuthStorage implements ClientAuthSuccessStorage {
  AuthSuccess? _stored;

  @override
  Future<AuthSuccess?> get() async => _stored;

  @override
  Future<void> set(AuthSuccess? data) async {
    _stored = data;
  }
}

void main() {
  group('AppDependencies', () {
    test('defaults AppConfig.fromEnvironment to mock mode and en', () {
      final config = AppConfig.fromEnvironment();
      expect(config.useMockServices, isTrue);
      expect(config.defaultLocale, 'en');
    });

    test(
      'initializeForBootstrap works without a running Serverpod server',
      () async {
        final dependencies = await AppDependencies.initializeForBootstrap();
        addTearDown(dependencies.dispose);

        expect(dependencies.isMockMode, isTrue);
        expect(
          dependencies.preferencesService.state.value.current.preferredLanguage,
          'en',
        );
        expect(dependencies.quickPhraseService.phrases.value, isNotEmpty);
        expect(
          (await dependencies.accessibilityProfileService.getProfile()).isGuest,
          isTrue,
        );
        expect(
          dependencies.speechCoordinator,
          isA<MockSpeechCoordinator>(),
        );
      },
    );

    test(
      'throws StateError when non-mock mode is requested without initialized '
      'client',
      () async {
        await expectLater(
          () => AppDependencies.initializeForBootstrap(
            config: const AppConfig(useMockServices: false),
          ),
          throwsA(isA<StateError>()),
        );
      },
    );

    test(
      'wires real Serverpod-backed services when USE_MOCK_SERVICES=false',
      () async {
        final testClient = sp.Client('http://localhost:8080/')
          ..authSessionManager = FlutterAuthSessionManager(
            storage: _InMemoryAuthStorage(),
          );
        final store = InMemoryKeyValueStore();

        final dependencies = await AppDependencies.initializeForBootstrap(
          config: const AppConfig(useMockServices: false),
          serverpodClient: testClient,
          keyValueStore: store,
        );
        addTearDown(dependencies.dispose);

        expect(dependencies.isMockMode, isFalse);
        expect(
          dependencies.preferencesService,
          isA<ServerpodPreferencesService>(),
        );
        expect(
          dependencies.quickPhraseService,
          isA<ServerpodQuickPhraseService>(),
        );
        expect(
          dependencies.accessibilityProfileService,
          isA<ServerpodAccessibilityProfileService>(),
        );
        expect(
          dependencies.speechCoordinator,
          isA<FlutterTtsSpeechCoordinator>(),
        );
        expect(
          (await dependencies.accessibilityProfileService.getProfile()).isGuest,
          isTrue,
        );
        expect(
          await dependencies.accessibilityProfileService.canEditProfile(),
          isFalse,
        );
        // Real mode never seeds mock starter phrases for an empty guest cache.
        expect(dependencies.quickPhraseService.phrases.value, isEmpty);
      },
    );

    testWidgets('AppDependenciesScope exposes dependencies to child shell', (
      tester,
    ) async {
      final dependencies = AppDependencies.mock();
      addTearDown(dependencies.dispose);

      AppDependencies? resolved;
      await tester.pumpWidget(
        AppDependenciesScope(
          dependencies: dependencies,
          child: Builder(
            builder: (context) {
              resolved = AppDependenciesScope.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(resolved, same(dependencies));
    });

    test(
      'preserves backward-compatible const constructor without speechCoordinator',
      () {
        final mock = AppDependencies.mock();
        final compat = AppDependencies(
          config: mock.config,
          preferencesService: mock.preferencesService,
          quickPhraseService: mock.quickPhraseService,
          accessibilityProfileService: mock.accessibilityProfileService,
          isMockMode: true,
        );
        addTearDown(mock.dispose);

        expect(compat.speechCoordinator, isNull);
        expect(mock.speechCoordinator, isA<MockSpeechCoordinator>());
      },
    );

    test('dispose disposes injected speechCoordinator', () async {
      final coordinator = MockSpeechCoordinator(manualCompletion: true);
      final dependencies = AppDependencies.mock(speechCoordinator: coordinator);
      final active = coordinator.speak(
        const SpeechRequest(
          owner: SpeechOwner.aacCommunication,
          text: 'Hello',
          priority: SpeechPriority.explicit,
        ),
      );

      dependencies.dispose();
      expect(await active, SpeechOutcome.cancelled);
    });
  });
}
