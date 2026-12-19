/// Stable route path constants for Samanvaya.
///
/// Route-generator wiring is intentionally deferred until shared navigation
/// and `AppDependencies` contracts are confirmed with Member 1.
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
}
