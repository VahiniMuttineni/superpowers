// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/config/app_dependencies.dart';
import '../../core/services/speech_coordinator.dart';
import '../../features/accessibility/models/sensory_profile.dart';
import '../../features/accessibility/screens/accessibility_home_screen.dart';
import '../../features/accessibility/screens/accessibility_profile_screen.dart';
import '../../features/accessibility/screens/quick_phrases_board_screen.dart';
import '../../features/accessibility/screens/visual_schedule_screen.dart';
import '../../features/environmental/screens/environmental_screen.dart';
import '../../navigation/placeholder_feature_screen.dart';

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
      signCommunication => SpeechOwner.signCommunication,
      environmental => SpeechOwner.environmental,
      quickPhrases => SpeechOwner.aacCommunication,
      _ => null,
    };
  }

  /// Builds a [Route] for named navigation inside `SamanvayaHomeShell`.
  ///
  /// Member 2, Member 3, `SignInScreen`, and `QuickPhrasesBoardScreen` can be
  /// overridden through optional builders without modifying route names.
  static Route<dynamic> onGenerateRoute(
    RouteSettings settings, {
    required AppDependencies dependencies,
    required Widget homeShell,
    WidgetBuilder? blindAssistanceBuilder,
    WidgetBuilder? signCommunicationBuilder,
    WidgetBuilder? environmentalBuilder,
    WidgetBuilder? signInBuilder,
    WidgetBuilder? quickPhrasesBuilder,
  }) {
    final name = settings.name ?? home;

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
      signCommunication =>
        signCommunicationBuilder ??
            (_) => const PlaceholderFeatureScreen(
              title: 'Deaf & Sign Communication',
              ownerLabel: 'Member 3',
              routePath: signCommunication,
              summary:
                  'Live speech-to-text captions, 3D sign-language avatar, and gesture recognition placeholder.',
              icon: Icons.sign_language_outlined,
            ),
      environmental =>
        environmentalBuilder ??
            (_) => EnvironmentalScreen(
              useLiveServices: !dependencies.isMockMode,
              showMockControls: dependencies.isMockMode,
            ),
      accessibility => (context) => AccessibilityHomeScreen(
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
        onOpenQuickPhrases: () => Navigator.of(context).pushNamed(quickPhrases),
        onOpenVisualSchedule: () =>
            Navigator.of(context).pushNamed(visualSchedules),
        onOpenEnvironmental: () =>
            Navigator.of(context).pushNamed(environmental),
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
