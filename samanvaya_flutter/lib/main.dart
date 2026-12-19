import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import 'app/theme/accessibility_theme_extension.dart';
import 'client.dart';
import 'core/config/app_config.dart';
import 'core/config/app_dependencies.dart';
import 'features/blind_assistance/providers/blind_assistance_controller.dart';
import 'features/blind_assistance/screens/blind_assistance_screen.dart';
import 'features/sign_communication/models/isl_animation_clip.dart';
import 'features/sign_communication/screens/sign_communication_screen.dart';
import 'features/sign_communication/services/keyframed_sign_avatar_service.dart';
import 'features/sign_communication/services/sign_avatar_service.dart';
import 'features/sign_communication/services/webview_avatar_renderer_adapter.dart';
import 'navigation/app_shell.dart';
import 'screens/sign_in_screen.dart';
import 'shared/widgets/samanvaya_editorial.dart';

/// Application bootstrap mode used to select the correct Blind Assistance
/// controller implementation without silently falling back to mocks on
/// supported native devices in live mode.
enum BlindAssistanceRuntimeMode {
  /// Explicitly requested mock mode (`USE_MOCK_SERVICES=true`).
  mock,

  /// Live browser mode (`camera_web` + shared TTS coordinator; simulated ML/OCR).
  webHybrid,

  /// Live Android/iOS mode (CameraX/AVFoundation + TFLite + ML Kit OCR + shared TTS).
  native,

  /// Non-web desktop platforms where native camera/TFLite plugins are unsupported.
  unsupportedDesktop,
}

/// Resolves the appropriate [BlindAssistanceRuntimeMode] for the active runtime.
BlindAssistanceRuntimeMode resolveBlindAssistanceRuntimeMode({
  required bool isMockMode,
  bool isWeb = kIsWeb,
  TargetPlatform? targetPlatform,
}) {
  if (isMockMode) {
    return BlindAssistanceRuntimeMode.mock;
  }
  if (isWeb) {
    return BlindAssistanceRuntimeMode.webHybrid;
  }
  final platform = targetPlatform ?? defaultTargetPlatform;
  if (platform == TargetPlatform.android || platform == TargetPlatform.iOS) {
    return BlindAssistanceRuntimeMode.native;
  }
  return BlindAssistanceRuntimeMode.unsupportedDesktop;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
  if (!config.useMockServices) {
    await initializeClient();
  }

  final dependencies = await AppDependencies.initializeForBootstrap(
    config: config,
    serverpodClient: config.useMockServices ? null : client,
  );

  runApp(
    SamanvayaApp(
      dependencies: dependencies,
      ownsDependencies: true,
    ),
  );
}

/// Root widget wiring all four Samanvaya modules into [SamanvayaHomeShell]
/// with a single application-owned [AppDependencies] container and shared
/// [SpeechCoordinator].
class SamanvayaApp extends StatefulWidget {
  const SamanvayaApp({
    super.key,
    required this.dependencies,
    this.ownsDependencies = false,
    this.initialTabIndex = 3,
    this.blindAssistanceControllerFactory,
    this.signAvatarServiceFactory,
    this.signInBuilder,
  });

  /// Shared dependency container initialized during bootstrap.
  final AppDependencies dependencies;

  /// When `true`, disposes [dependencies] when this widget leaves the tree.
  final bool ownsDependencies;

  /// Initial primary tab index (`0` Blind, `1` Sign, `2` Environment, `3` Accessibility).
  final int initialTabIndex;

  /// Optional test hook overriding controller construction for Blind Assistance.
  final BlindAssistanceController Function(AppDependencies dependencies)?
  blindAssistanceControllerFactory;

  /// Optional test hook overriding avatar service construction for Sign Communication.
  final SignAvatarService Function(AppDependencies dependencies)?
  signAvatarServiceFactory;

  /// Optional test hook overriding the `/sign-in` route builder.
  final WidgetBuilder? signInBuilder;

  @override
  State<SamanvayaApp> createState() => _SamanvayaAppState();
}

class _SamanvayaAppState extends State<SamanvayaApp> {
  @override
  void dispose() {
    if (widget.ownsDependencies) {
      widget.dependencies.dispose();
    }
    super.dispose();
  }

  Widget _buildBlindAssistance(BuildContext context) {
    final mode = resolveBlindAssistanceRuntimeMode(
      isMockMode: widget.dependencies.isMockMode,
    );
    return _BlindAssistanceHost(
      dependencies: widget.dependencies,
      runtimeMode: mode,
      controllerFactory: widget.blindAssistanceControllerFactory,
    );
  }

  Widget _buildSignCommunication(BuildContext context) {
    return _SignCommunicationHost(
      dependencies: widget.dependencies,
      avatarServiceFactory: widget.signAvatarServiceFactory,
    );
  }

  Widget _buildSignIn(BuildContext context) {
    final override = widget.signInBuilder;
    if (override != null) {
      return override(context);
    }
    if (widget.dependencies.isMockMode) {
      return _MockModeSignInNotice(
        onBack: () => Navigator.of(context).maybePop(),
      );
    }
    return SignInScreen(
      onContinueAsGuest: () => Navigator.of(context).maybePop(),
      child: _AuthenticatedAccountView(
        dependencies: widget.dependencies,
        onReturn: () => Navigator.of(context).maybePop(),
        onSignOut: () => client.auth.signOutDevice(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SamanvayaHomeShell(
      dependencies: widget.dependencies,
      initialTabIndex: widget.initialTabIndex,
      blindAssistanceBuilder: _buildBlindAssistance,
      signCommunicationBuilder: _buildSignCommunication,
      signInBuilder: _buildSignIn,
    );
  }
}

/// Owns and disposes a single [BlindAssistanceController] for the lifetime of
/// the Blind Assistance tab/route so camera hardware and speech release cleanly
/// whenever the user navigates away.
class _BlindAssistanceHost extends StatefulWidget {
  const _BlindAssistanceHost({
    required this.dependencies,
    required this.runtimeMode,
    this.controllerFactory,
  });

  final AppDependencies dependencies;
  final BlindAssistanceRuntimeMode runtimeMode;
  final BlindAssistanceController Function(AppDependencies dependencies)?
  controllerFactory;

  @override
  State<_BlindAssistanceHost> createState() => _BlindAssistanceHostState();
}

class _BlindAssistanceHostState extends State<_BlindAssistanceHost> {
  late final BlindAssistanceController _controller;

  @override
  void initState() {
    super.initState();
    final factory = widget.controllerFactory;
    if (factory != null) {
      _controller = factory(widget.dependencies);
    } else {
      final prefs = widget.dependencies.preferencesService;
      final speech = widget.dependencies.speechCoordinator;
      _controller = switch (widget.runtimeMode) {
        BlindAssistanceRuntimeMode.native => BlindAssistanceController.native(
          preferencesService: prefs,
          speechCoordinator: speech,
        ),
        BlindAssistanceRuntimeMode.webHybrid =>
          BlindAssistanceController.webHybrid(
            preferencesService: prefs,
            speechCoordinator: speech,
          ),
        BlindAssistanceRuntimeMode.mock ||
        BlindAssistanceRuntimeMode.unsupportedDesktop =>
          BlindAssistanceController.mock(
            preferencesService: prefs,
            speechCoordinator: speech,
          ),
      };
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlindAssistanceScreen(
      controller: _controller,
      preferencesService: widget.dependencies.preferencesService,
      speechCoordinator: widget.dependencies.speechCoordinator,
      showPreviewStateMenu: widget.dependencies.isMockMode,
    );
  }
}

/// Owns and disposes a single [KeyframedSignAvatarService] backed by the
/// bundled licensed temporary humanoid GLB fixture (`assets/avatar/temporary_humanoid_fixture.glb`)
/// and Three.js `WebViewAvatarRendererAdapter` on supported Web/mobile runtimes.
///
/// Uses an original empty neutral rest pose and an empty supported vocabulary
/// list so zero unlicensed Sign-Kit/ResQSign animation clips are loaded.
class _SignCommunicationHost extends StatefulWidget {
  const _SignCommunicationHost({
    required this.dependencies,
    this.avatarServiceFactory,
  });

  final AppDependencies dependencies;
  final SignAvatarService Function(AppDependencies dependencies)?
  avatarServiceFactory;

  @override
  State<_SignCommunicationHost> createState() => _SignCommunicationHostState();
}

class _SignCommunicationHostState extends State<_SignCommunicationHost> {
  static final IslAnimationClip _neutralRestPose = IslAnimationClip(
    id: 'NEUTRAL_REST',
    category: 'default_pose',
    durationMs: 400,
    stages: const <List<IslKeyframeStep>>[],
    isWordTranslation: false,
  );

  SignAvatarService? _avatarService;

  @override
  void initState() {
    super.initState();
    final factory = widget.avatarServiceFactory;
    if (factory != null) {
      _avatarService = factory(widget.dependencies);
    } else if (kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      _avatarService = KeyframedSignAvatarService(
        rendererAdapter: WebViewAvatarRendererAdapter(),
        preloadedDefaultPose: _neutralRestPose,
        supportedVocabulary: const <String>[],
        reduceMotion: widget
            .dependencies
            .preferencesService
            .state
            .value
            .current
            .reduceMotion,
      );
    }
  }

  @override
  void dispose() {
    final service = _avatarService;
    if (service != null) {
      service.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SignCommunicationScreen(signAvatarService: _avatarService);
  }
}

/// Editorial return view displayed on `/sign-in` once the user is signed in.
class _AuthenticatedAccountView extends StatelessWidget {
  const _AuthenticatedAccountView({
    required this.dependencies,
    required this.onReturn,
    required this.onSignOut,
  });

  final AppDependencies dependencies;
  final VoidCallback onReturn;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(a11y.pagePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SamanvayaHeroPanel(
                eyebrow: 'Samanvaya Account',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      'You are signed in',
                      style: textTheme.headlineSmall?.copyWith(
                        color: a11y.onHeroSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your accessibility preferences and AAC quick phrases '
                      'sync securely with your Samanvaya Serverpod account.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: a11y.onHeroMuted,
                      ),
                    ),
                    SizedBox(height: a11y.sectionSpacing),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: a11y.onHeroSurface,
                        foregroundColor: colors.onSurface,
                      ),
                      onPressed: onReturn,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('Back to Samanvaya'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: a11y.onHeroSurface,
                        side: BorderSide(
                          color: a11y.onHeroSurface.withValues(alpha: 0.45),
                        ),
                      ),
                      onPressed: () async {
                        try {
                          await onSignOut();
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Sign out failed: $error'),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Honest editorial notice shown on `/sign-in` when running explicitly in
/// offline mock mode (`USE_MOCK_SERVICES=true`). Never simulates sign-in.
class _MockModeSignInNotice extends StatelessWidget {
  const _MockModeSignInNotice({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Sign In')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(a11y.pagePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(a11y.cardPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SamanvayaSectionHeader(
                        eyebrow: 'Offline Mock Mode',
                        title: 'Backend authentication disabled',
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'This session was started with USE_MOCK_SERVICES=true, '
                        'so no Serverpod client is connected. Run the app with '
                        '--dart-define=USE_MOCK_SERVICES=false to sign in with '
                        'a live Serverpod backend.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      SizedBox(height: a11y.sectionSpacing),
                      FilledButton.icon(
                        onPressed: onBack,
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Back to Samanvaya'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
