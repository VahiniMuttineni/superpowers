import '../services/accessibility_profile_service.dart';
import '../services/mock_accessibility_profile_service.dart';
import '../services/mock_preferences_service.dart';
import '../services/mock_quick_phrase_service.dart';
import '../services/preferences_service.dart';
import '../services/quick_phrase_service.dart';
import 'app_config.dart';

/// Shared dependency injection container owned by Member 1.
///
/// Keeps all feature modules decoupled from Serverpod client internals so
/// development and tests work seamlessly in mock mode before Stage 5 database
/// migrations are applied.
class AppDependencies {
  const AppDependencies({
    required this.config,
    required this.preferencesService,
    required this.quickPhraseService,
    required this.accessibilityProfileService,
    required this.isMockMode,
  });

  /// Creates an isolated in-memory mock container that requires no running
  /// Serverpod server or PostgreSQL database.
  factory AppDependencies.mock({
    AppConfig config = const AppConfig(useMockServices: true),
    UserPreferencesDraft initialPreferences = const UserPreferencesDraft(),
    List<QuickPhraseItem>? seedPhrases,
    UserDisplayProfile initialProfile = UserDisplayProfile.guest,
  }) {
    return AppDependencies(
      config: config,
      preferencesService: MockPreferencesService(
        initialDraft: initialPreferences,
      ),
      quickPhraseService: MockQuickPhraseService(
        seedPhrases: seedPhrases,
      ),
      accessibilityProfileService: MockAccessibilityProfileService(
        initialProfile: initialProfile,
      ),
      isMockMode: true,
    );
  }

  /// Bootstrap factory called from `main.dart` (Member 1).
  ///
  /// Loads initial preference and quick-phrase state before rendering Member 4's
  /// application shell. Real Serverpod-backed adapters are not implemented yet;
  /// passing `useMockServices: false` throws [UnimplementedError] rather than
  /// silently falling back to in-memory mocks.
  static Future<AppDependencies> initializeForBootstrap({
    AppConfig? config,
  }) async {
    final resolvedConfig = config ?? AppConfig.fromEnvironment();
    if (!resolvedConfig.useMockServices) {
      throw UnimplementedError(
        'Real Serverpod backend services are not implemented yet. '
        'Run with USE_MOCK_SERVICES=true (the default) or use '
        'AppDependencies.mock().',
      );
    }
    final dependencies = AppDependencies.mock(config: resolvedConfig);
    await dependencies.preferencesService.load();
    await dependencies.quickPhraseService.load();
    return dependencies;
  }

  final AppConfig config;
  final PreferencesService preferencesService;
  final QuickPhraseService quickPhraseService;
  final AccessibilityProfileService accessibilityProfileService;

  /// `true` when services are wired to local in-memory mocks.
  final bool isMockMode;

  /// Disposes resources held by all shared services.
  void dispose() {
    preferencesService.dispose();
    quickPhraseService.dispose();
  }
}
