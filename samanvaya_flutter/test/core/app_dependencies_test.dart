import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/config/app_config.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/services/app_shell_contract.dart';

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
      },
    );

    test('throws UnimplementedError when non-mock mode is requested', () async {
      await expectLater(
        () => AppDependencies.initializeForBootstrap(
          config: const AppConfig(useMockServices: false),
        ),
        throwsA(isA<UnimplementedError>()),
      );
    });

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
  });
}
