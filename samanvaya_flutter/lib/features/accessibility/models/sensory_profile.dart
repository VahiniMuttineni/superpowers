import 'package:flutter/foundation.dart';

/// Immutable sensory-friendly display profile matching the documented Member 4
/// contract in `docs/api_contracts.md` Section 7.9.
///
/// This is a pure value object; binding it to Member 1's `PreferencesService`
/// is deferred until shared service contracts are confirmed.
@immutable
class SensoryProfile {
  const SensoryProfile({
    this.sensoryFriendlyMode = false,
    this.simplifiedLayout = false,
    this.reduceMotion = false,
    this.highContrast = false,
    this.textScale = 1.0,
  });

  /// Default balanced accessibility profile.
  const SensoryProfile.defaults() : this();

  /// Minimum allowed text scale factor per API/database contracts.
  static const double minTextScale = 0.8;

  /// Maximum allowed text scale factor per API/database contracts.
  static const double maxTextScale = 2.0;

  /// Calmer colors, lower flash intensity, and gentler feedback cadence.
  final bool sensoryFriendlyMode;

  /// Larger spacing, fewer simultaneous cards/badges, and simpler layouts.
  final bool simplifiedLayout;

  /// Minimizes or disables decorative and transitional animations.
  final bool reduceMotion;

  /// High-contrast surface, text, and border styling.
  final bool highContrast;

  /// Requested linear text scale factor (expected within `[0.8, 2.0]`).
  final double textScale;

  /// Whether [textScale] is finite and inside `[0.8, 2.0]`.
  bool get isValid =>
      textScale.isFinite &&
      textScale >= minTextScale &&
      textScale <= maxTextScale;

  /// Returns a copy with [textScale] clamped into `[0.8, 2.0]` (falling back
  /// to `1.0` when non-finite).
  SensoryProfile clamped() {
    final safeScale = textScale.isFinite
        ? textScale.clamp(minTextScale, maxTextScale)
        : 1.0;
    return copyWith(textScale: safeScale);
  }

  /// Returns a new [SensoryProfile] with selected fields replaced.
  SensoryProfile copyWith({
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? reduceMotion,
    bool? highContrast,
    double? textScale,
  }) {
    return SensoryProfile(
      sensoryFriendlyMode: sensoryFriendlyMode ?? this.sensoryFriendlyMode,
      simplifiedLayout: simplifiedLayout ?? this.simplifiedLayout,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      highContrast: highContrast ?? this.highContrast,
      textScale: textScale ?? this.textScale,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SensoryProfile &&
        other.sensoryFriendlyMode == sensoryFriendlyMode &&
        other.simplifiedLayout == simplifiedLayout &&
        other.reduceMotion == reduceMotion &&
        other.highContrast == highContrast &&
        other.textScale == textScale;
  }

  @override
  int get hashCode => Object.hash(
    sensoryFriendlyMode,
    simplifiedLayout,
    reduceMotion,
    highContrast,
    textScale,
  );
}
