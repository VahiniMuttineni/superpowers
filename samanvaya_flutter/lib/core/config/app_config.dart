/// Runtime configuration for Samanvaya core bootstrap and dependency wiring.
class AppConfig {
  const AppConfig({
    this.useMockServices = true,
    this.defaultLocale = 'en',
  });

  /// Reads configuration from compile-time `--dart-define` values.
  ///
  /// Defaults to `useMockServices: true` during parallel development until
  /// Stage 5 backend models and migrations are deployed.
  factory AppConfig.fromEnvironment() {
    const useMocks = bool.fromEnvironment(
      'USE_MOCK_SERVICES',
      defaultValue: true,
    );
    const locale = String.fromEnvironment(
      'DEFAULT_LOCALE',
      defaultValue: 'en',
    );
    return const AppConfig(
      useMockServices: useMocks,
      defaultLocale: locale,
    );
  }

  /// When `true`, `AppDependencies` wires in-memory mock services so the app
  /// runs without a live Serverpod server or PostgreSQL database.
  final bool useMockServices;

  /// Initial fallback BCP-47 locale tag (MVP starts with English `'en'`).
  final String defaultLocale;
}
