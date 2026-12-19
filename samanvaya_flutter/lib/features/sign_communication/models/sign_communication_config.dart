import 'package:flutter/foundation.dart';

import '../../../core/services/preferences_service.dart';

/// Read-only accessibility and locale configuration consumed by Member 3.
///
/// Mirrors the relevant fields from Member 1's `UserPreferences` /
/// `PreferencesService` contract so the feature works standalone in mock mode
/// and binds directly once `lib/core/` is wired.
@immutable
class SignCommunicationConfig {
  const SignCommunicationConfig({
    this.preferredLanguage = 'en',
    this.voiceLocale,
    this.textScale = 1.0,
    this.highContrast = false,
    this.reduceMotion = false,
    this.sensoryFriendlyMode = false,
    this.simplifiedLayout = false,
    this.captionsEnabled = true,
    this.audioAlertsEnabled = true,
    this.visualAlertsEnabled = true,
  });

  /// Creates a [SignCommunicationConfig] from Member 1's shared
  /// [UserPreferencesDraft] contract.
  factory SignCommunicationConfig.fromPreferencesDraft(
    UserPreferencesDraft draft,
  ) {
    return SignCommunicationConfig(
      preferredLanguage: draft.preferredLanguage,
      voiceLocale: draft.voiceLocale,
      textScale: draft.textScale,
      highContrast: draft.highContrast,
      reduceMotion: draft.reduceMotion,
      sensoryFriendlyMode: draft.sensoryFriendlyMode,
      simplifiedLayout: draft.simplifiedLayout,
      captionsEnabled: draft.captionsEnabled,
      audioAlertsEnabled: draft.audioAlertsEnabled,
      visualAlertsEnabled: draft.visualAlertsEnabled,
    );
  }

  final String preferredLanguage;
  final String? voiceLocale;
  final double textScale;
  final bool highContrast;
  final bool reduceMotion;
  final bool sensoryFriendlyMode;
  final bool simplifiedLayout;
  final bool captionsEnabled;
  final bool audioAlertsEnabled;
  final bool visualAlertsEnabled;

  /// Effective locale prioritizing [voiceLocale] over [preferredLanguage].
  String get effectiveLocale {
    final override = voiceLocale?.trim();
    if (override != null && override.isNotEmpty) {
      return override;
    }
    return preferredLanguage.trim().isEmpty ? 'en' : preferredLanguage.trim();
  }

  /// Clamped text scale matching the backend contract range `[0.8, 2.0]`.
  double get clampedTextScale => textScale.clamp(0.8, 2.0).toDouble();

  /// Sign-language standard targeted by Member 3's bundled vocabulary.
  String get signLanguageStandard => 'ISL';

  SignCommunicationConfig copyWith({
    String? preferredLanguage,
    String? voiceLocale,
    bool clearVoiceLocale = false,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? visualAlertsEnabled,
  }) {
    return SignCommunicationConfig(
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      voiceLocale: clearVoiceLocale ? null : (voiceLocale ?? this.voiceLocale),
      textScale: textScale ?? this.textScale,
      highContrast: highContrast ?? this.highContrast,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      sensoryFriendlyMode: sensoryFriendlyMode ?? this.sensoryFriendlyMode,
      simplifiedLayout: simplifiedLayout ?? this.simplifiedLayout,
      captionsEnabled: captionsEnabled ?? this.captionsEnabled,
      audioAlertsEnabled: audioAlertsEnabled ?? this.audioAlertsEnabled,
      visualAlertsEnabled: visualAlertsEnabled ?? this.visualAlertsEnabled,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SignCommunicationConfig &&
            runtimeType == other.runtimeType &&
            preferredLanguage == other.preferredLanguage &&
            voiceLocale == other.voiceLocale &&
            textScale == other.textScale &&
            highContrast == other.highContrast &&
            reduceMotion == other.reduceMotion &&
            sensoryFriendlyMode == other.sensoryFriendlyMode &&
            simplifiedLayout == other.simplifiedLayout &&
            captionsEnabled == other.captionsEnabled &&
            audioAlertsEnabled == other.audioAlertsEnabled &&
            visualAlertsEnabled == other.visualAlertsEnabled;
  }

  @override
  int get hashCode => Object.hash(
    preferredLanguage,
    voiceLocale,
    textScale,
    highContrast,
    reduceMotion,
    sensoryFriendlyMode,
    simplifiedLayout,
    captionsEnabled,
    audioAlertsEnabled,
    visualAlertsEnabled,
  );
}
