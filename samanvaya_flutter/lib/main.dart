import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import 'app/routes/app_routes.dart';
import 'app/theme/accessibility_theme_extension.dart';
import 'client.dart';
import 'core/config/app_config.dart';
import 'core/config/app_dependencies.dart';
import 'core/models/assistance_profile.dart';
import 'core/services/accessibility_profile_service.dart';
import 'core/services/anonymous_auth_service.dart';
import 'core/services/assistance_profile_store.dart';
import 'features/accessibility/screens/quick_phrases_board_screen.dart';
import 'features/blind_assistance/providers/blind_assistance_controller.dart';
import 'features/blind_assistance/screens/blind_assistance_screen.dart';
import 'features/sign_communication/screens/sign_communication_screen.dart';
import 'features/sign_communication/services/sign_avatar_service.dart';
import 'navigation/app_shell.dart';
import 'screens/landing_screen.dart';
import 'screens/profile_selection_screen.dart';
import 'screens/sign_in_screen.dart';
import 'shared/widgets/samanvaya_editorial.dart';
import 'shared/widgets/samanvaya_intro_overlay.dart';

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
  final profileController = AssistanceProfileController();
  await profileController.load();
  final anonymousAuthService = config.useMockServices
      ? AnonymousAuthService.mock()
      : AnonymousAuthService.fromClient(
          client: client,
          waitForSessionRestore: authValidationFuture != null
              ? () async {
                  await authValidationFuture;
                }
              : null,
        );

  runApp(
    SamanvayaApp(
      dependencies: dependencies,
      profileController: profileController,
      anonymousAuthService: anonymousAuthService,
      ownsDependencies: true,
    ),
  );
}

enum _OnboardingStage { landing, profileSelection, complete }

/// Root widget wiring all four Samanvaya modules into [SamanvayaHomeShell]
/// with a single application-owned [AppDependencies] container and shared
/// [SpeechCoordinator].
class SamanvayaApp extends StatefulWidget {
  const SamanvayaApp({
    super.key,
    required this.dependencies,
    this.profileController,
    this.anonymousAuthService,
    this.showIntro = true,
    this.ownsDependencies = false,
    this.initialTabIndex = 3,
    this.blindAssistanceControllerFactory,
    this.signAvatarServiceFactory,
    this.signInBuilder,
  });

  /// Shared dependency container initialized during bootstrap.
  final AppDependencies dependencies;

  /// Optional local-only accessibility profile controller enabling the landing
  /// page -> profile selection -> personalized dashboard flow.
  final AssistanceProfileController? profileController;

  /// Optional coordinator establishing an individual anonymous Serverpod
  /// session on first-time onboarding completion without email or OTP.
  final AnonymousAuthService? anonymousAuthService;

  /// Plays the animated SAMANVAYA brand intro on fresh launch/reload when
  /// [profileController] is supplied.
  final bool showIntro;

  /// When `true`, disposes [dependencies] (and owned profile controller) when
  /// this widget leaves the tree.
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
  late _OnboardingStage _stage;
  late bool _showIntro;
  bool _openedFromSwitcher = false;
  bool _isAuthenticating = false;
  String? _authErrorMessage;
  AssistanceProfile? _pendingProfile;

  @override
  void initState() {
    super.initState();
    // Separate startup navigation state from persistent auth/profile state:
    // every fresh launch, reload, or visit to `/` starts on the landing page
    // (preceded by the skippable brand intro) whenever onboarding is enabled.
    _stage = widget.profileController == null
        ? _OnboardingStage.complete
        : _OnboardingStage.landing;
    _showIntro = widget.profileController != null && widget.showIntro;
  }

  @override
  void dispose() {
    if (widget.ownsDependencies) {
      widget.profileController?.dispose();
      widget.dependencies.dispose();
    }
    super.dispose();
  }

  void _openProfileSwitcher() {
    setState(() {
      _openedFromSwitcher = true;
      _authErrorMessage = null;
      _pendingProfile = null;
      _stage = _OnboardingStage.profileSelection;
    });
  }

  Future<void> _selectProfileAndEnter(AssistanceProfile profile) async {
    final controller = widget.profileController;

    // Switching accessibility profiles inside the dashboard never creates a
    // new server account and preserves all existing preferences, quick phrases,
    // and session identity.
    if (_openedFromSwitcher || widget.anonymousAuthService == null) {
      await controller?.selectProfile(profile);
      if (mounted) {
        setState(() {
          _openedFromSwitcher = false;
          _authErrorMessage = null;
          _pendingProfile = null;
          _stage = _OnboardingStage.complete;
        });
      }
      return;
    }

    if (_isAuthenticating) {
      return;
    }

    setState(() {
      _isAuthenticating = true;
      _authErrorMessage = null;
      _pendingProfile = profile;
    });

    // ensureSession() waits for background session restoration and reuses any
    // existing valid anonymous or email account without creating duplicates.
    final result = await widget.anonymousAuthService!.ensureSession();
    if (!mounted) {
      return;
    }

    if (result.isSuccess) {
      await controller?.selectProfile(profile);
      if (mounted) {
        setState(() {
          _openedFromSwitcher = false;
          _isAuthenticating = false;
          _authErrorMessage = null;
          _pendingProfile = null;
          _stage = _OnboardingStage.complete;
        });
      }
      return;
    }

    // Backend unavailable or rate-limited: stay honest, do not fake auth.
    setState(() {
      _isAuthenticating = false;
      _authErrorMessage = result.message;
    });
  }

  Future<void> _continueLocalOnly() async {
    final profile = _pendingProfile;
    if (profile == null) {
      return;
    }
    await widget.profileController?.selectProfile(profile);
    if (mounted) {
      setState(() {
        _openedFromSwitcher = false;
        _isAuthenticating = false;
        _authErrorMessage = null;
        _pendingProfile = null;
        _stage = _OnboardingStage.complete;
      });
    }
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
      key: const ValueKey<String>('workspace_sign_full'),
      dependencies: widget.dependencies,
      avatarServiceFactory: widget.signAvatarServiceFactory,
      workspaceMode: SignWorkspaceMode.full,
    );
  }

  Widget _buildLiveCaptions(BuildContext context) {
    return _SignCommunicationHost(
      key: const ValueKey<String>('workspace_live_captions'),
      dependencies: widget.dependencies,
      workspaceMode: SignWorkspaceMode.liveCaptionsOnly,
    );
  }

  Widget _buildTextToSign(BuildContext context) {
    return _SignCommunicationHost(
      key: const ValueKey<String>('workspace_text_to_sign'),
      dependencies: widget.dependencies,
      avatarServiceFactory: widget.signAvatarServiceFactory,
      workspaceMode: SignWorkspaceMode.textToSignOnly,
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

  Widget _buildQuickPhrases(BuildContext context) {
    if (widget.dependencies.isMockMode) {
      return const QuickPhrasesBoardScreen();
    }
    return QuickPhrasesBoardScreen(
      authStateListenable: client.auth.authInfoListenable,
      isAuthenticatedProvider: () => client.auth.isAuthenticated,
      onSignInRequested: () =>
          Navigator.of(context).pushNamed(AppRoutes.signIn),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileController = widget.profileController;
    final activeProfile = profileController?.profile;

    Widget? onboardingHome;
    if (profileController != null && _stage != _OnboardingStage.complete) {
      final landingScreen = SamanvayaLandingScreen(
        onGetStarted: () => setState(() {
          _showIntro = false;
          _openedFromSwitcher = false;
          _authErrorMessage = null;
          _pendingProfile = null;
          _stage = _OnboardingStage.profileSelection;
        }),
      );
      final prefs = widget.dependencies.preferencesService.state.value.current;

      onboardingHome = switch (_stage) {
        _OnboardingStage.landing =>
          _showIntro
              ? Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    ExcludeSemantics(
                      child: ExcludeFocus(child: landingScreen),
                    ),
                    SamanvayaIntroOverlay(
                      reduceMotion: prefs.reduceMotion,
                      highContrast: prefs.highContrast,
                      onComplete: () {
                        if (mounted) {
                          setState(() => _showIntro = false);
                        }
                      },
                    ),
                  ],
                )
              : landingScreen,
        _OnboardingStage.profileSelection => AssistanceProfileSelectionScreen(
          initialSelection: _pendingProfile ?? activeProfile,
          speechCoordinator: widget.dependencies.speechCoordinator,
          isSubmitting: _isAuthenticating,
          authErrorMessage: _authErrorMessage,
          onRetryAuth: _pendingProfile != null
              ? () => _selectProfileAndEnter(_pendingProfile!)
              : null,
          onContinueLocalOnly: _pendingProfile != null
              ? _continueLocalOnly
              : null,
          onBack: _openedFromSwitcher
              ? () => setState(() {
                  _openedFromSwitcher = false;
                  _authErrorMessage = null;
                  _pendingProfile = null;
                  _stage = _OnboardingStage.complete;
                })
              : () => setState(() {
                  _authErrorMessage = null;
                  _pendingProfile = null;
                  _stage = _OnboardingStage.landing;
                }),
          onContinue: _selectProfileAndEnter,
        ),
        _OnboardingStage.complete => null,
      };
    }

    return SamanvayaHomeShell(
      dependencies: widget.dependencies,
      initialTabIndex: widget.initialTabIndex,
      activeProfile: activeProfile,
      onSwitchProfile: profileController != null ? _openProfileSwitcher : null,
      onboardingHome: onboardingHome,
      blindAssistanceBuilder: _buildBlindAssistance,
      signCommunicationBuilder: _buildSignCommunication,
      liveCaptionsBuilder: _buildLiveCaptions,
      textToSignBuilder: _buildTextToSign,
      signInBuilder: _buildSignIn,
      quickPhrasesBuilder: _buildQuickPhrases,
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

/// Host for [SignCommunicationScreen].
///
/// By default delegates realistic CC0 avatar ownership (`samanvaya_office_man_cc0.glb`
/// with relaxed neutral pose and `allowTemporaryFixtureFallback: false`),
/// lazy initialization, `highContrast`/`reduceMotion` syncing, and disposal
/// directly to [SignCommunicationScreen], while allowing tests to inject a
/// custom [avatarServiceFactory].
class _SignCommunicationHost extends StatefulWidget {
  const _SignCommunicationHost({
    super.key,
    required this.dependencies,
    this.avatarServiceFactory,
    this.workspaceMode = SignWorkspaceMode.full,
  });

  final AppDependencies dependencies;
  final SignAvatarService Function(AppDependencies dependencies)?
  avatarServiceFactory;
  final SignWorkspaceMode workspaceMode;

  @override
  State<_SignCommunicationHost> createState() => _SignCommunicationHostState();
}

class _SignCommunicationHostState extends State<_SignCommunicationHost> {
  SignAvatarService? _customAvatarService;

  @override
  void initState() {
    super.initState();
    final factory = widget.avatarServiceFactory;
    if (factory != null &&
        widget.workspaceMode != SignWorkspaceMode.liveCaptionsOnly) {
      _customAvatarService = factory(widget.dependencies);
    }
  }

  @override
  void dispose() {
    final service = _customAvatarService;
    if (service != null) {
      service.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SignCommunicationScreen(
      workspaceMode: widget.workspaceMode,
      signAvatarService: _customAvatarService,
    );
  }
}

/// Editorial return view displayed on `/sign-in` once the user is signed in.
///
/// Clearly distinguishes email-authenticated accounts from OTP-free anonymous
/// device sessions without claiming anonymous-to-email account linking works.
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
              child: FutureBuilder<UserDisplayProfile>(
                future: dependencies.accessibilityProfileService.getProfile(),
                builder: (context, snapshot) {
                  final email = snapshot.data?.email;
                  final hasEmail = email != null && email.isNotEmpty;

                  return SamanvayaHeroPanel(
                    eyebrow: hasEmail ? 'Email Account' : 'Device Session',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Text(
                          hasEmail
                              ? 'You are signed in with email'
                              : 'Active OTP-free device session',
                          style: textTheme.headlineSmall?.copyWith(
                            color: a11y.onHeroSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          hasEmail
                              ? 'Signed in as $email. Your accessibility '
                                    'preferences and AAC quick phrases sync '
                                    'with your Samanvaya Serverpod account.'
                              : 'Your accessibility preferences and AAC quick '
                                    'phrases are stored in an individual '
                                    'Serverpod session on this device. Your '
                                    'selected accessibility profile stays local '
                                    'to this device. Linking an anonymous '
                                    'session to an email account or syncing '
                                    'anonymous data across devices is not '
                                    'currently supported.',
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
                  );
                },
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
