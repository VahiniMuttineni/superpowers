// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../app/theme/accessibility_theme_extension.dart';
import '../../core/config/app_dependencies.dart';
import '../../core/models/assistance_profile.dart';
import '../../core/services/speech_coordinator.dart';
import '../../features/accessibility/models/sensory_profile.dart';
import '../../features/accessibility/screens/accessibility_home_screen.dart';
import '../../features/accessibility/screens/accessibility_profile_screen.dart';
import '../../features/accessibility/screens/quick_phrases_board_screen.dart';
import '../../features/accessibility/screens/visual_schedule_screen.dart';
import '../../features/environmental/screens/environmental_screen.dart';
import '../../navigation/placeholder_feature_screen.dart';
import '../../shared/widgets/samanvaya_editorial.dart';

/// Stable route path constants and route generator for Samanvaya.
abstract final class AppRoutes {
  /// Root application shell (`SamanvayaHomeShell`).
  static const String home = '/';

  /// Starter sign-in screen (`SignInScreen`, owned by Member 1).
  static const String signIn = '/sign-in';

  /// Blind and visual assistance feature (`BlindAssistanceScreen`, Member 2).
  static const String blindAssistance = '/blind-assistance';

  /// Deaf and sign communication feature (`SignCommunicationScreen`, Member 3).
  static const String signCommunication = '/sign-communication';

  /// Dedicated Live Captions & Typed Reply page (Hearing Assistance).
  static const String liveCaptions = '/live-captions';

  /// Dedicated Text-to-Sign & realistic 3D avatar page (Hearing & Speech).
  static const String textToSign = '/text-to-sign';

  /// Environmental assistance feature (`EnvironmentalScreen`, Member 4).
  static const String environmental = '/environmental';

  /// Accessibility hub (`AccessibilityHomeScreen`, Member 4).
  static const String accessibility = '/accessibility';

  /// Accessibility profile & preferences (`AccessibilityProfileScreen`, Member 4).
  static const String accessibilityPreferences = '/accessibility/preferences';

  /// AAC quick-phrases board (`QuickPhrasesBoardScreen`, Member 4).
  static const String quickPhrases = '/accessibility/aac';

  /// Local-first visual schedules (`VisualScheduleScreen`, Member 4).
  static const String visualSchedules = '/accessibility/schedules';

  /// All documented route paths in canonical order.
  static const List<String> all = <String>[
    home,
    signIn,
    blindAssistance,
    signCommunication,
    liveCaptions,
    textToSign,
    environmental,
    accessibility,
    accessibilityPreferences,
    quickPhrases,
    visualSchedules,
  ];

  /// Maps a named route to its documented [SpeechOwner] for shared TTS
  /// coordination (returns `null` for non-speaking routes).
  static SpeechOwner? speechOwnerForRoute(String? routeName) {
    return switch (routeName) {
      blindAssistance => SpeechOwner.blindAssistance,
      signCommunication ||
      liveCaptions ||
      textToSign => SpeechOwner.signCommunication,
      environmental => SpeechOwner.environmental,
      quickPhrases => SpeechOwner.aacCommunication,
      _ => null,
    };
  }

  /// Builds a [Route] for named navigation inside `SamanvayaHomeShell`.
  ///
  /// When [activeProfile] is supplied, routes outside that profile's visible
  /// workspace set are safely redirected to a workspace-unavailable screen
  /// offering navigation back to the active profile's default workspace or
  /// **Switch profile** (personalized UX visibility rule — not a security role).
  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    required AppDependencies dependencies,
    required Widget homeShell,
    AssistanceProfile? activeProfile,
    VoidCallback? onSwitchProfile,
    WidgetBuilder? blindAssistanceBuilder,
    WidgetBuilder? signCommunicationBuilder,
    WidgetBuilder? liveCaptionsBuilder,
    WidgetBuilder? textToSignBuilder,
    WidgetBuilder? environmentalBuilder,
    WidgetBuilder? signInBuilder,
    WidgetBuilder? quickPhrasesBuilder,
  }) {
    final name = settings.name ?? home;

    if (activeProfile != null && !activeProfile.isRouteAllowed(name)) {
      return MaterialPageRoute<dynamic>(
        settings: settings,
        builder: (context) => ProfileUnavailableRouteScreen(
          profile: activeProfile,
          requestedRoute: name,
          onGoHome: () => Navigator.of(
            context,
          ).pushNamedAndRemoveUntil(home, (_) => false),
          onSwitchProfile: onSwitchProfile,
        ),
      );
    }

    final WidgetBuilder pageBuilder = switch (name) {
      home => (_) => homeShell,
      signIn =>
        signInBuilder ??
            (_) => const PlaceholderFeatureScreen(
              title: 'Sign In',
              ownerLabel: 'Member 1',
              routePath: signIn,
              summary:
                  'Serverpod authentication wrapper (connect SignInScreen via signInBuilder in main.dart).',
              icon: Icons.login,
            ),
      blindAssistance =>
        blindAssistanceBuilder ??
            (_) => const PlaceholderFeatureScreen(
              title: 'Blind & Visual Assistance',
              ownerLabel: 'Member 2',
              routePath: blindAssistance,
              summary:
                  'Camera, object and person detection, obstacle awareness, and OCR placeholder.',
              icon: Icons.visibility_outlined,
            ),
      liveCaptions =>
        liveCaptionsBuilder ??
            (_) => const PlaceholderFeatureScreen(
              title: 'Live Captions',
              ownerLabel: 'Member 3',
              routePath: liveCaptions,
              summary:
                  'Live speech-to-text captions and typed reply workspace.',
              icon: Icons.closed_caption_outlined,
            ),
      textToSign =>
        textToSignBuilder ??
            (_) => const PlaceholderFeatureScreen(
              title: 'Text-to-Sign',
              ownerLabel: 'Member 3',
              routePath: textToSign,
              summary: 'Text-to-Sign input and realistic 3D avatar workspace.',
              icon: Icons.sign_language_outlined,
            ),
      signCommunication =>
        (activeProfile == AssistanceProfile.hearing &&
                liveCaptionsBuilder != null)
            ? liveCaptionsBuilder
            : (activeProfile == AssistanceProfile.speech &&
                  textToSignBuilder != null)
            ? textToSignBuilder
            : (signCommunicationBuilder ??
                  (_) => const PlaceholderFeatureScreen(
                    title: 'Deaf & Sign Communication',
                    ownerLabel: 'Member 3',
                    routePath: signCommunication,
                    summary:
                        'Live speech-to-text captions, 3D sign-language avatar, and gesture recognition placeholder.',
                    icon: Icons.sign_language_outlined,
                  )),
      environmental =>
        environmentalBuilder ??
            (_) => EnvironmentalScreen(
              useLiveServices: !dependencies.isMockMode,
              showMockControls: dependencies.isMockMode,
              visualNavigationOnly: activeProfile == AssistanceProfile.hearing,
            ),
      accessibility => (context) => AccessibilityHomeScreen(
        pageTitle: activeProfile != null
            ? '${activeProfile.title} · Settings'
            : 'Accessibility',
        environmentalButtonLabel: activeProfile == AssistanceProfile.hearing
            ? 'Visual Navigation'
            : (activeProfile == AssistanceProfile.visual
                  ? 'Environmental & Navigation'
                  : 'Environmental & weather'),
        showQuickPhrasesSection: activeProfile?.showAacCommunication ?? true,
        initialSensoryProfile: SensoryProfile(
          sensoryFriendlyMode: dependencies
              .preferencesService
              .state
              .value
              .current
              .sensoryFriendlyMode,
          simplifiedLayout: dependencies
              .preferencesService
              .state
              .value
              .current
              .simplifiedLayout,
          reduceMotion:
              dependencies.preferencesService.state.value.current.reduceMotion,
          highContrast:
              dependencies.preferencesService.state.value.current.highContrast,
          textScale:
              dependencies.preferencesService.state.value.current.textScale,
        ),
        onSensoryProfileChanged: (profile) {
          final current = dependencies.preferencesService.state.value.current;
          dependencies.preferencesService.update(
            current.copyWith(
              sensoryFriendlyMode: profile.sensoryFriendlyMode,
              simplifiedLayout: profile.simplifiedLayout,
              reduceMotion: profile.reduceMotion,
              highContrast: profile.highContrast,
              textScale: profile.textScale,
            ),
          );
        },
        onOpenProfile: () =>
            Navigator.of(context).pushNamed(accessibilityPreferences),
        onOpenQuickPhrases:
            (activeProfile == null || activeProfile.showAacCommunication)
            ? () => Navigator.of(context).pushNamed(quickPhrases)
            : null,
        onOpenVisualSchedule: () =>
            Navigator.of(context).pushNamed(visualSchedules),
        onOpenEnvironmental:
            (activeProfile == null || activeProfile.showEnvironmentalNavigation)
            ? () => Navigator.of(context).pushNamed(environmental)
            : null,
      ),
      accessibilityPreferences => (context) => AccessibilityProfileScreen(
        onSignInRequested: () => Navigator.of(context).pushNamed(signIn),
      ),
      quickPhrases =>
        quickPhrasesBuilder ?? (_) => const QuickPhrasesBoardScreen(),
      visualSchedules => (_) => const VisualScheduleScreen(),
      _ => (_) => PlaceholderFeatureScreen(
        title: 'Route not found',
        ownerLabel: 'Samanvaya',
        routePath: name,
        summary: 'No screen is registered for "$name".',
        icon: Icons.error_outline,
        initialStatus: PlaceholderFeatureStatus.unavailable,
        showStatePreviewControls: false,
      ),
    };

    return MaterialPageRoute<dynamic>(settings: settings, builder: pageBuilder);
  }
}

/// Safe fallback shown if a user directly navigates to a route outside their
/// active accessibility profile. This is a personalized visibility safeguard,
/// not an authorization restriction.
class ProfileUnavailableRouteScreen extends StatelessWidget {
  const ProfileUnavailableRouteScreen({
    super.key,
    required this.profile,
    required this.requestedRoute,
    required this.onGoHome,
    this.onSwitchProfile,
  });

  final AssistanceProfile profile;
  final String requestedRoute;
  final VoidCallback onGoHome;
  final VoidCallback? onSwitchProfile;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(profile.title)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(a11y.pagePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                key: const Key('profile_route_redirect_card'),
                child: Padding(
                  padding: EdgeInsets.all(a11y.cardPadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SamanvayaEyebrow('PERSONALIZED WORKSPACE'),
                      const SizedBox(height: 6),
                      Text(
                        'Not shown in ${profile.title}',
                        style: textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'This tool ($requestedRoute) is not part of your '
                        'selected ${profile.title} workspace. You can return '
                        'to ${profile.defaultWorkspaceTitle} or switch '
                        'accessibility profiles anytime without losing your '
                        'saved preferences or phrases.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      SizedBox(height: a11y.sectionSpacing),
                      FilledButton.icon(
                        key: const Key('profile_redirect_home_button'),
                        onPressed: onGoHome,
                        icon: const Icon(Icons.arrow_back),
                        label: Text('Go to ${profile.defaultWorkspaceTitle}'),
                      ),
                      if (onSwitchProfile != null) ...<Widget>[
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          key: const Key('profile_redirect_switch_button'),
                          onPressed: onSwitchProfile,
                          icon: const Icon(Icons.switch_account_outlined),
                          label: const Text('Switch profile'),
                        ),
                      ],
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
