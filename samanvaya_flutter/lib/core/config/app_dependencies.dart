import 'package:samanvaya_client/samanvaya_client.dart' as sp;

import '../../client.dart' as app_client;
import '../services/accessibility_profile_service.dart';
import '../services/flutter_tts_speech_coordinator.dart';
import '../services/local_key_value_store.dart';
import '../services/mock_accessibility_profile_service.dart';
import '../services/mock_preferences_service.dart';
import '../services/mock_quick_phrase_service.dart';
import '../services/mock_speech_coordinator.dart';
import '../services/preferences_service.dart';
import '../services/quick_phrase_service.dart';
import '../services/serverpod_accessibility_profile_service.dart';
import '../services/serverpod_preferences_service.dart';
import '../services/serverpod_quick_phrase_service.dart';
import '../services/speech_coordinator.dart';
import 'app_config.dart';

/// Shared dependency injection container owned by Member 1.
///
/// Keeps all feature modules decoupled from Serverpod client internals so
/// development and tests work seamlessly in mock mode (`USE_MOCK_SERVICES=true`)
/// and switch to real Serverpod-backed adapters when `USE_MOCK_SERVICES=false`.
class AppDependencies {
  const AppDependencies({
    required this.config,
    required this.preferencesService,
    required this.quickPhraseService,
    required this.accessibilityProfileService,
    required this.isMockMode,
    this.speechCoordinator,
  });

  /// Creates an isolated in-memory mock container that requires no running
  /// Serverpod server or PostgreSQL database.
  factory AppDependencies.mock({
    AppConfig config = const AppConfig(useMockServices: true),
    UserPreferencesDraft initialPreferences = const UserPreferencesDraft(),
    List<QuickPhraseItem>? seedPhrases,
    UserDisplayProfile initialProfile = UserDisplayProfile.guest,
    SpeechCoordinator? speechCoordinator,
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
      speechCoordinator:
          speechCoordinator ??
          MockSpeechCoordinator(defaultLocale: config.defaultLocale),
      isMockMode: true,
    );
  }

  /// Creates a container backed by real Serverpod endpoints, per-user
  /// isolated local caching, and a single shared [FlutterTtsSpeechCoordinator].
  /// Never silently substitutes mock data.
  factory AppDependencies.serverpod({
    required sp.Client serverpodClient,
    AppConfig config = const AppConfig(useMockServices: false),
    LocalKeyValueStore? keyValueStore,
    SpeechCoordinator? speechCoordinator,
  }) {
    final store = keyValueStore ?? SharedPreferencesKeyValueStore();
    return AppDependencies(
      config: config,
      preferencesService: ServerpodPreferencesService.fromClient(
        client: serverpodClient,
        store: store,
      ),
      quickPhraseService: ServerpodQuickPhraseService.fromClient(
        client: serverpodClient,
        store: store,
      ),
      accessibilityProfileService:
          ServerpodAccessibilityProfileService.fromClient(
            client: serverpodClient,
            store: store,
          ),
      speechCoordinator:
          speechCoordinator ??
          FlutterTtsSpeechCoordinator(defaultLocale: config.defaultLocale),
      isMockMode: false,
    );
  }

  /// Bootstrap factory called from `main.dart` (Member 1).
  ///
  /// Loads initial preference and quick-phrase state before rendering Member 4's
  /// application shell. When `useMockServices` is `false`, reuses
  /// [serverpodClient] (or the global `client` initialized by
  /// `initializeClient()` in `lib/client.dart`) and wires the real
  /// Serverpod-backed services without silently falling back to mocks.
  static Future<AppDependencies> initializeForBootstrap({
    AppConfig? config,
    sp.Client? serverpodClient,
    LocalKeyValueStore? keyValueStore,
    SpeechCoordinator? speechCoordinator,
  }) async {
    final resolvedConfig = config ?? AppConfig.fromEnvironment();
    if (resolvedConfig.useMockServices) {
      final dependencies = AppDependencies.mock(
        config: resolvedConfig,
        speechCoordinator: speechCoordinator,
      );
      await dependencies.preferencesService.load();
      await dependencies.quickPhraseService.load();
      return dependencies;
    }

    final sp.Client resolvedClient;
    try {
      resolvedClient = serverpodClient ?? app_client.client;
    } on Error catch (error) {
      if (error.toString().contains('has not been initialized')) {
        throw StateError(
          'Serverpod client is not initialized. Call initializeClient() first '
          'or pass serverpodClient to AppDependencies.initializeForBootstrap().',
        );
      }
      rethrow;
    }

    final dependencies = AppDependencies.serverpod(
      serverpodClient: resolvedClient,
      config: resolvedConfig,
      keyValueStore: keyValueStore,
      speechCoordinator: speechCoordinator,
    );

    // PreferencesService.load() hydrates cache immediately and records any
    // sync failure in state.value.errorMessage without dropping local edits.
    await dependencies.preferencesService.load();

    // QuickPhraseService.load() hydrates per-user cache before contacting the
    // server; if the device starts offline, keep the cached phrases loaded
    // rather than blocking app startup or substituting mock data. Direct calls
    // to quickPhraseService.load() still propagate RPC/network errors.
    try {
      await dependencies.quickPhraseService.load();
    } on Exception {
      // Cache was already loaded into quickPhraseService.phrases.
    }

    return dependencies;
  }

  final AppConfig config;
  final PreferencesService preferencesService;
  final QuickPhraseService quickPhraseService;
  final AccessibilityProfileService accessibilityProfileService;

  /// Shared single-engine TTS playback coordinator used by Members 2, 3, and 4.
  ///
  /// Optional on the base `const AppDependencies(...)` constructor for backward
  /// compatibility; always populated by [AppDependencies.mock],
  /// [AppDependencies.serverpod], and [AppDependencies.initializeForBootstrap].
  final SpeechCoordinator? speechCoordinator;

  /// `true` when services are wired to local in-memory mocks.
  final bool isMockMode;

  /// Disposes resources held by all shared services.
  void dispose() {
    preferencesService.dispose();
    quickPhraseService.dispose();
    speechCoordinator?.dispose();
    final profileService = accessibilityProfileService;
    if (profileService is ServerpodAccessibilityProfileService) {
      profileService.dispose();
    }
  }
}
