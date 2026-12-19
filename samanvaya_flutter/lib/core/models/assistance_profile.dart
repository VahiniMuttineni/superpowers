/// Local-only personalized accessibility profile chosen during onboarding.
///
/// Privacy invariant: This selection is stored ONLY on the user's device via
/// `shared_preferences` (`samanvaya.assistance_profile.v1`) and is NOT
/// persisted to PostgreSQL as sensitive disability information.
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

  /// Ordered canonical shell tab indices (`0` Blind, `1` Sign, `2` Environment,
  /// `3` Accessibility) prioritized for this profile while keeping all four
  /// modules accessible.
  List<int> get orderedTabIndices => switch (this) {
    AssistanceProfile.visual => const <int>[0, 2, 3, 1],
    AssistanceProfile.hearing => const <int>[1, 2, 3, 0],
    AssistanceProfile.speech => const <int>[3, 1, 2, 0],
  };

  /// Canonical module index opened by default for this profile.
  int get defaultCanonicalTabIndex => orderedTabIndices.first;

  /// Respectful, honest feature highlights (explicitly flagging preview/demo
  /// items rather than advertising incomplete capabilities as fully live).
  List<String> get prioritizedCapabilities => switch (this) {
    AssistanceProfile.visual => const <String>[
      'Object and person detection (device/demo)',
      'OCR text reading (device/demo)',
      'Text-to-speech announcements',
      'Environmental awareness & weather',
      'GPS and voice navigation',
      'Haptic alert feedback',
    ],
    AssistanceProfile.hearing => const <String>[
      'Live captions workspace (demo preview)',
      'Text communication tools',
      '3D sign avatar workspace',
      'Visual navigation instructions',
      'Visual and vibration feedback',
    ],
    AssistanceProfile.speech => const <String>[
      'AAC communication board',
      'Quick phrases',
      'Text-to-speech playback',
      'Custom saved phrases',
      'Live captions & text-to-sign workspace',
    ],
  };

  /// Spoken onboarding description for screen readers and optional TTS readout.
  String get spokenSummary =>
      '$title. $subtitle Prioritizes ${prioritizedCapabilities.join(', ')}.';

  /// Concise personalized guidance banner displayed inside the dashboard.
  String get dashboardGuidance => switch (this) {
    AssistanceProfile.visual =>
      'Your dashboard prioritizes visual assistance, environmental GPS voice '
          'navigation, and haptic feedback. All other modules remain available.',
    AssistanceProfile.hearing =>
      'Your dashboard prioritizes visual communication, the 3D sign avatar, '
          'captions preview, and visual navigation guidance. All other modules remain available.',
    AssistanceProfile.speech =>
      'Your dashboard prioritizes your AAC communication board, quick phrases, '
          'and text-to-speech playback. All other modules remain available.',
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
