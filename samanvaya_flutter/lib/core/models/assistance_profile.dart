/// Canonical shell workspace identifiers shared across profile-specific
/// navigation, routing guards, and workspace visibility rules.
///
/// NOTE: These are personalized UI visibility rules — NOT backend authorization
/// roles or medical classifications.
abstract final class SamanvayaWorkspaceTab {
  /// Blind & Visual Assistance (camera detection, OCR, TTS, haptics).
  static const int blindAssistance = 0;

  /// Text-to-Sign & realistic 3D avatar studio (shared by Hearing and Speech).
  static const int signCommunication = 1;

  /// Environmental & Navigation Assistance (or visual-only navigation under
  /// [AssistanceProfile.hearing]).
  static const int environmental = 2;

  /// Accessibility & Settings hub.
  static const int accessibilitySettings = 3;

  /// Dedicated AAC Communication board (quick phrases, saved phrases, TTS).
  static const int aacCommunication = 4;

  /// Dedicated Live Captions & Typed Reply conversation page (Hearing only).
  static const int liveCaptions = 5;
}

/// Local-only personalized accessibility profile chosen during onboarding.
///
/// Privacy invariant: This selection is stored ONLY on the user's device via
/// `shared_preferences` (`samanvaya.assistance_profile.v1`) and is NOT
/// persisted to PostgreSQL as sensitive disability information.
///
/// Profile visibility rules determine which modules appear in navigation,
/// dashboard shortcuts, settings, and direct internal routes. They are
/// personalized UX preferences, never security/authorization roles.
enum AssistanceProfile {
  visual,
  hearing,
  speech;

  String get title => switch (this) {
    AssistanceProfile.visual => 'Visual Assistance',
    AssistanceProfile.hearing => 'Hearing Assistance',
    AssistanceProfile.speech => 'Speech Assistance',
  };

  String get subtitle => switch (this) {
    AssistanceProfile.visual => 'For blind and visually impaired users.',
    AssistanceProfile.hearing => 'For deaf and hard of hearing users.',
    AssistanceProfile.speech => 'For non-speaking and speech impaired users.',
  };

  String get shortLabel => switch (this) {
    AssistanceProfile.visual => 'Visual',
    AssistanceProfile.hearing => 'Hearing',
    AssistanceProfile.speech => 'Speech',
  };

  /// Exact canonical tab indices visible in this profile's navigation shell.
  ///
  /// - **Visual Assistance:** Visual Assistance (`0`), Environment & GPS (`2`),
  ///   Accessibility (`3`).
  /// - **Hearing Assistance:** Live Captions (`5`), Text-to-Sign (`1`),
  ///   Visual Navigation (`2`), Accessibility (`3`).
  /// - **Speech Assistance:** AAC Communication (`4`), Text-to-Sign (`1`),
  ///   Accessibility (`3`).
  List<int> get visibleTabIndices => switch (this) {
    AssistanceProfile.visual => const <int>[
      SamanvayaWorkspaceTab.blindAssistance,
      SamanvayaWorkspaceTab.environmental,
      SamanvayaWorkspaceTab.accessibilitySettings,
    ],
    AssistanceProfile.hearing => const <int>[
      SamanvayaWorkspaceTab.liveCaptions,
      SamanvayaWorkspaceTab.signCommunication,
      SamanvayaWorkspaceTab.environmental,
      SamanvayaWorkspaceTab.accessibilitySettings,
    ],
    AssistanceProfile.speech => const <int>[
      SamanvayaWorkspaceTab.aacCommunication,
      SamanvayaWorkspaceTab.signCommunication,
      SamanvayaWorkspaceTab.accessibilitySettings,
    ],
  };

  /// Alias for [visibleTabIndices] kept for callers using the previous name.
  List<int> get orderedTabIndices => visibleTabIndices;

  /// Canonical module index opened by default for this profile.
  int get defaultCanonicalTabIndex => visibleTabIndices.first;

  /// Whether [canonicalTabIndex] is visible in this profile.
  bool isTabVisible(int canonicalTabIndex) =>
      visibleTabIndices.contains(canonicalTabIndex);

  /// Whether blind camera detection and OCR are visible.
  bool get showBlindAssistance => this == AssistanceProfile.visual;

  /// Whether live speech-to-text captions are visible.
  bool get showLiveCaptions => this == AssistanceProfile.hearing;

  /// Whether the 3D Text-to-Sign avatar workspace is visible.
  bool get showTextToSign =>
      this == AssistanceProfile.hearing || this == AssistanceProfile.speech;

  /// Whether GPS environmental / navigation tools are visible.
  bool get showEnvironmentalNavigation =>
      this == AssistanceProfile.visual || this == AssistanceProfile.hearing;

  /// Whether weather & atmospheric summaries are shown in navigation.
  bool get showWeatherSummary => this == AssistanceProfile.visual;

  /// Whether navigation should automatically speak turn-by-turn announcements
  /// by default (always disabled automatically for Hearing Assistance while
  /// preserving user-controlled preferences).
  bool get autoVoiceNavigationByDefault => this == AssistanceProfile.visual;

  /// Whether the AAC communication board & quick phrases are visible.
  bool get showAacCommunication => this == AssistanceProfile.speech;

  /// Display title of the default workspace for this profile.
  String get defaultWorkspaceTitle => switch (this) {
    AssistanceProfile.visual => 'Visual Assistance',
    AssistanceProfile.hearing => 'Live Captions',
    AssistanceProfile.speech => 'AAC Communication',
  };

  /// Navigation label for a canonical tab under this profile.
  String navLabelForTab(int canonicalTabIndex) => switch (canonicalTabIndex) {
    SamanvayaWorkspaceTab.blindAssistance => 'Visual Assistance',
    SamanvayaWorkspaceTab.liveCaptions => 'Live Captions',
    SamanvayaWorkspaceTab.signCommunication => 'Text-to-Sign',
    SamanvayaWorkspaceTab.environmental =>
      this == AssistanceProfile.hearing
          ? 'Visual Navigation'
          : 'Environment & GPS',
    SamanvayaWorkspaceTab.aacCommunication => 'AAC Communication',
    _ => 'Accessibility',
  };

  /// Descriptive tooltip for a canonical tab under this profile.
  String navTooltipForTab(int canonicalTabIndex) => switch (canonicalTabIndex) {
    SamanvayaWorkspaceTab.blindAssistance => 'Visual Assistance',
    SamanvayaWorkspaceTab.liveCaptions => 'Live Captions',
    SamanvayaWorkspaceTab.signCommunication => 'Text-to-Sign',
    SamanvayaWorkspaceTab.environmental =>
      this == AssistanceProfile.hearing
          ? 'Visual Navigation'
          : 'Environment & GPS',
    SamanvayaWorkspaceTab.aacCommunication => 'AAC Communication',
    _ => 'Accessibility',
  };

  /// Centralized route visibility check for direct internal route navigation.
  ///
  /// Uses exact canonical route path strings from `AppRoutes` to avoid
  /// circular imports between core models and UI route builders.
  bool isRouteAllowed(String routeName) {
    return switch (routeName) {
      '/' ||
      '/accessibility' ||
      '/accessibility/preferences' ||
      '/accessibility/schedules' ||
      '/sign-in' => true,
      '/blind-assistance' => showBlindAssistance,
      '/live-captions' => showLiveCaptions,
      '/text-to-sign' => showTextToSign,
      '/sign-communication' => showLiveCaptions || showTextToSign,
      '/environmental' => showEnvironmentalNavigation,
      '/accessibility/aac' => showAacCommunication,
      _ => true,
    };
  }

  /// Respectful, honest feature highlights accurately matching the tools
  /// displayed inside each personalized workspace.
  List<String> get prioritizedCapabilities => switch (this) {
    AssistanceProfile.visual => const <String>[
      'Live camera, object & person detection (device/demo)',
      'OCR printed-text reading (device/demo)',
      'Text-to-speech announcements & haptic alerts',
      'GPS location, weather & environmental awareness',
      'Walking & wheelchair routing with voice navigation',
      'Accessibility & screen-reader settings',
    ],
    AssistanceProfile.hearing => const <String>[
      'Live captions workspace (demo preview)',
      '3D Text-to-Sign avatar & 4 pending-review drafts',
      'GPS map with walking & wheelchair routes',
      'Visual turn-by-turn directions (no auto voice)',
      'Visual & vibration feedback preferences',
      'Accessibility settings',
    ],
    AssistanceProfile.speech => const <String>[
      'AAC communication board & Quick Phrases',
      'Custom saved phrases with text-to-speech playback',
      'Text-to-Sign 3D avatar workspace',
      'Gesture playback, pause, resume & stop controls',
      'Communication & speech playback preferences',
      'Accessibility settings',
    ],
  };

  /// Spoken onboarding description for screen readers and optional TTS readout.
  String get spokenSummary =>
      '$title. $subtitle Includes ${prioritizedCapabilities.join(', ')}.';

  /// Concise personalized guidance banner displayed inside the dashboard.
  String get dashboardGuidance => switch (this) {
    AssistanceProfile.visual =>
      'Showing Blind & Visual Assistance, Environmental & Navigation '
          'Assistance, and Accessibility & Settings. Switch profiles anytime.',
    AssistanceProfile.hearing =>
      'Showing Sign Communication, Visual Navigation (without automatic voice '
          'guidance), and Accessibility & Settings. Switch profiles anytime.',
    AssistanceProfile.speech =>
      'Showing AAC Communication, Text-to-Sign, and Accessibility & Settings. '
          'Switch profiles anytime.',
  };

  static AssistanceProfile? fromStorageValue(String? raw) {
    if (raw == null || raw.isEmpty) {
      return null;
    }
    for (final value in AssistanceProfile.values) {
      if (value.name == raw) {
        return value;
      }
    }
    return null;
  }
}
