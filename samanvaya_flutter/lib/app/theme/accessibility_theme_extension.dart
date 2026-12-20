import 'dart:ui' show lerpDouble;

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'samanvaya_colors.dart';

/// Shared accessibility, sensory-friendly, and editorial design tokens exposed
/// via `Theme.of(context).extension<AccessibilityThemeExtension>()`.
///
/// Accepts plain primitive values so the theme layer stays decoupled from
/// Member 1's `PreferencesService`.
@immutable
class AccessibilityThemeExtension
    extends ThemeExtension<AccessibilityThemeExtension> {
  const AccessibilityThemeExtension({
    required this.sensoryFriendlyMode,
    required this.simplifiedLayout,
    required this.reduceMotion,
    required this.highContrast,
    required this.textScale,
    required this.pagePadding,
    required this.cardPadding,
    required this.sectionSpacing,
    required this.itemSpacing,
    required this.borderWidth,
    required this.minTouchTarget,
    required this.animationDuration,
    this.cardRadius = 16.0,
    this.heroSurface = SamanvayaColors.heroDark,
    this.onHeroSurface = SamanvayaColors.heroInk,
    this.onHeroMuted = SamanvayaColors.heroMuted,
    this.secondarySurface = SamanvayaColors.cream,
    this.subtleBorder = SamanvayaColors.border,
    this.accent = SamanvayaColors.bronze,
    this.accentSoft = SamanvayaColors.bronzeSoft,
    this.success = SamanvayaColors.sage,
    this.successSoft = SamanvayaColors.sageSoft,
  });

  /// Enables calmer, lower-stimulation colors and gentler visual cues.
  final bool sensoryFriendlyMode;

  /// Increases spacing and reduces visual clutter for simpler screens.
  final bool simplifiedLayout;

  /// Minimizes or disables decorative and transitional animations.
  final bool reduceMotion;

  /// Strengthens contrast ratios and outlines across interactive controls.
  final bool highContrast;

  /// Clamped user text scale factor in `[0.8, 2.0]`.
  final double textScale;

  /// Outer horizontal/vertical padding for route-level content.
  final double pagePadding;

  /// Inner padding for cards and grouped surfaces.
  final double cardPadding;

  /// Vertical gap between distinct sections.
  final double sectionSpacing;

  /// Vertical/horizontal gap between sibling items.
  final double itemSpacing;

  /// Default outline stroke width for cards, inputs, and controls.
  final double borderWidth;

  /// Minimum interactive tap target size (WCAG / Material baseline ≥ 48 dp).
  final double minTouchTarget;

  /// Standard duration for state transitions (`Duration.zero` when reduced).
  final Duration animationDuration;

  /// Consistent corner radius for rounded editorial cards and panels.
  final double cardRadius;

  /// Background surface for dark hero / summary panels.
  final Color heroSurface;

  /// Primary text color on [heroSurface].
  final Color onHeroSurface;

  /// Secondary/eyebrow text color on [heroSurface].
  final Color onHeroMuted;

  /// Soft secondary panel background (cream in light mode).
  final Color secondarySurface;

  /// Subtle hairline border color.
  final Color subtleBorder;

  /// Warm bronze/terracotta accent color.
  final Color accent;

  /// Soft accent tint background.
  final Color accentSoft;

  /// Muted sage green success color.
  final Color success;

  /// Soft sage green background tint for completion/fresh states.
  final Color successSoft;

  /// Standard layout and editorial tokens reflecting current flags.
  factory AccessibilityThemeExtension.fromFlags({
    required bool sensoryFriendlyMode,
    required bool simplifiedLayout,
    required bool reduceMotion,
    required bool highContrast,
    required double textScale,
    Brightness brightness = Brightness.light,
  }) {
    final Duration duration;
    if (reduceMotion) {
      duration = Duration.zero;
    } else if (sensoryFriendlyMode) {
      duration = const Duration(milliseconds: 140);
    } else {
      duration = const Duration(milliseconds: 220);
    }

    final isDark = brightness == Brightness.dark;

    final Color heroSurface;
    final Color onHeroSurface;
    final Color onHeroMuted;
    final Color secondarySurface;
    final Color subtleBorder;
    final Color accent;
    final Color accentSoft;
    final Color success;
    final Color successSoft;

    if (highContrast) {
      heroSurface = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
      onHeroSurface = isDark
          ? const Color(0xFF000000)
          : const Color(0xFFFFFFFF);
      onHeroMuted = isDark ? const Color(0xFF222222) : const Color(0xFFE0E0E0);
      secondarySurface = isDark
          ? const Color(0xFF1A1A1A)
          : const Color(0xFFEEEEEE);
      subtleBorder = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
      accent = isDark ? const Color(0xFFFFE066) : const Color(0xFF003B73);
      accentSoft = isDark ? const Color(0xFF332B00) : const Color(0xFFE6F0FA);
      success = isDark ? const Color(0xFF90EE90) : const Color(0xFF005A00);
      successSoft = isDark ? const Color(0xFF003300) : const Color(0xFFE5F6E5);
    } else if (isDark) {
      heroSurface = SamanvayaColors.heroDarkElevated;
      onHeroSurface = SamanvayaColors.heroInk;
      onHeroMuted = SamanvayaColors.darkMuted;
      secondarySurface = SamanvayaColors.darkSurface;
      subtleBorder = SamanvayaColors.darkBorder;
      accent = SamanvayaColors.darkSage;
      accentSoft = SamanvayaColors.darkSageSoft;
      success = SamanvayaColors.darkSage;
      successSoft = SamanvayaColors.darkSageSoft;
    } else if (sensoryFriendlyMode) {
      heroSurface = const Color(0xFF2F4C3F);
      onHeroSurface = SamanvayaColors.heroInk;
      onHeroMuted = SamanvayaColors.heroMuted;
      secondarySurface = SamanvayaColors.sensoryCream;
      subtleBorder = SamanvayaColors.sensoryBorder;
      accent = SamanvayaColors.sage;
      accentSoft = SamanvayaColors.sensoryCream;
      success = const Color(0xFF4A6E56);
      successSoft = const Color(0xFFE4ECE5);
    } else {
      heroSurface = SamanvayaColors.heroDark;
      onHeroSurface = SamanvayaColors.heroInk;
      onHeroMuted = SamanvayaColors.heroMuted;
      secondarySurface = SamanvayaColors.cream;
      subtleBorder = SamanvayaColors.border;
      accent = SamanvayaColors.bronze;
      accentSoft = SamanvayaColors.bronzeSoft;
      success = SamanvayaColors.sage;
      successSoft = SamanvayaColors.sageSoft;
    }

    return AccessibilityThemeExtension(
      sensoryFriendlyMode: sensoryFriendlyMode,
      simplifiedLayout: simplifiedLayout,
      reduceMotion: reduceMotion,
      highContrast: highContrast,
      textScale: textScale,
      pagePadding: simplifiedLayout ? 24.0 : 16.0,
      cardPadding: simplifiedLayout ? 24.0 : 16.0,
      sectionSpacing: simplifiedLayout ? 28.0 : 20.0,
      itemSpacing: simplifiedLayout ? 16.0 : 12.0,
      borderWidth: highContrast ? 2.0 : 1.0,
      minTouchTarget: simplifiedLayout ? 56.0 : 48.0,
      animationDuration: duration,
      cardRadius: 16.0,
      heroSurface: heroSurface,
      onHeroSurface: onHeroSurface,
      onHeroMuted: onHeroMuted,
      secondarySurface: secondarySurface,
      subtleBorder: subtleBorder,
      accent: accent,
      accentSoft: accentSoft,
      success: success,
      successSoft: successSoft,
    );
  }

  /// Convenience accessor returning the extension from [context], falling back
  /// to standard defaults if a widget is rendered outside `AppTheme`.
  static AccessibilityThemeExtension of(BuildContext context) {
    return Theme.of(context).extension<AccessibilityThemeExtension>() ??
        AccessibilityThemeExtension.fromFlags(
          sensoryFriendlyMode: false,
          simplifiedLayout: false,
          reduceMotion: false,
          highContrast: false,
          textScale: 1.0,
        );
  }

  @override
  AccessibilityThemeExtension copyWith({
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? reduceMotion,
    bool? highContrast,
    double? textScale,
    double? pagePadding,
    double? cardPadding,
    double? sectionSpacing,
    double? itemSpacing,
    double? borderWidth,
    double? minTouchTarget,
    Duration? animationDuration,
    double? cardRadius,
    Color? heroSurface,
    Color? onHeroSurface,
    Color? onHeroMuted,
    Color? secondarySurface,
    Color? subtleBorder,
    Color? accent,
    Color? accentSoft,
    Color? success,
    Color? successSoft,
  }) {
    return AccessibilityThemeExtension(
      sensoryFriendlyMode: sensoryFriendlyMode ?? this.sensoryFriendlyMode,
      simplifiedLayout: simplifiedLayout ?? this.simplifiedLayout,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      highContrast: highContrast ?? this.highContrast,
      textScale: textScale ?? this.textScale,
      pagePadding: pagePadding ?? this.pagePadding,
      cardPadding: cardPadding ?? this.cardPadding,
      sectionSpacing: sectionSpacing ?? this.sectionSpacing,
      itemSpacing: itemSpacing ?? this.itemSpacing,
      borderWidth: borderWidth ?? this.borderWidth,
      minTouchTarget: minTouchTarget ?? this.minTouchTarget,
      animationDuration: animationDuration ?? this.animationDuration,
      cardRadius: cardRadius ?? this.cardRadius,
      heroSurface: heroSurface ?? this.heroSurface,
      onHeroSurface: onHeroSurface ?? this.onHeroSurface,
      onHeroMuted: onHeroMuted ?? this.onHeroMuted,
      secondarySurface: secondarySurface ?? this.secondarySurface,
      subtleBorder: subtleBorder ?? this.subtleBorder,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
    );
  }

  @override
  AccessibilityThemeExtension lerp(
    ThemeExtension<AccessibilityThemeExtension>? other,
    double t,
  ) {
    if (other is! AccessibilityThemeExtension) {
      return this;
    }

    return AccessibilityThemeExtension(
      sensoryFriendlyMode: t < 0.5
          ? sensoryFriendlyMode
          : other.sensoryFriendlyMode,
      simplifiedLayout: t < 0.5 ? simplifiedLayout : other.simplifiedLayout,
      reduceMotion: t < 0.5 ? reduceMotion : other.reduceMotion,
      highContrast: t < 0.5 ? highContrast : other.highContrast,
      textScale: lerpDouble(textScale, other.textScale, t) ?? textScale,
      pagePadding: lerpDouble(pagePadding, other.pagePadding, t) ?? pagePadding,
      cardPadding: lerpDouble(cardPadding, other.cardPadding, t) ?? cardPadding,
      sectionSpacing:
          lerpDouble(sectionSpacing, other.sectionSpacing, t) ?? sectionSpacing,
      itemSpacing: lerpDouble(itemSpacing, other.itemSpacing, t) ?? itemSpacing,
      borderWidth: lerpDouble(borderWidth, other.borderWidth, t) ?? borderWidth,
      minTouchTarget:
          lerpDouble(minTouchTarget, other.minTouchTarget, t) ?? minTouchTarget,
      animationDuration: t < 0.5 ? animationDuration : other.animationDuration,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t) ?? cardRadius,
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t) ?? heroSurface,
      onHeroSurface:
          Color.lerp(onHeroSurface, other.onHeroSurface, t) ?? onHeroSurface,
      onHeroMuted: Color.lerp(onHeroMuted, other.onHeroMuted, t) ?? onHeroMuted,
      secondarySurface:
          Color.lerp(secondarySurface, other.secondarySurface, t) ??
          secondarySurface,
      subtleBorder:
          Color.lerp(subtleBorder, other.subtleBorder, t) ?? subtleBorder,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t) ?? accentSoft,
      success: Color.lerp(success, other.success, t) ?? success,
      successSoft: Color.lerp(successSoft, other.successSoft, t) ?? successSoft,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AccessibilityThemeExtension &&
        other.sensoryFriendlyMode == sensoryFriendlyMode &&
        other.simplifiedLayout == simplifiedLayout &&
        other.reduceMotion == reduceMotion &&
        other.highContrast == highContrast &&
        other.textScale == textScale &&
        other.pagePadding == pagePadding &&
        other.cardPadding == cardPadding &&
        other.sectionSpacing == sectionSpacing &&
        other.itemSpacing == itemSpacing &&
        other.borderWidth == borderWidth &&
        other.minTouchTarget == minTouchTarget &&
        other.animationDuration == animationDuration &&
        other.cardRadius == cardRadius &&
        other.heroSurface == heroSurface &&
        other.onHeroSurface == onHeroSurface &&
        other.onHeroMuted == onHeroMuted &&
        other.secondarySurface == secondarySurface &&
        other.subtleBorder == subtleBorder &&
        other.accent == accent &&
        other.accentSoft == accentSoft &&
        other.success == success &&
        other.successSoft == successSoft;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
    sensoryFriendlyMode,
    simplifiedLayout,
    reduceMotion,
    highContrast,
    textScale,
    pagePadding,
    cardPadding,
    sectionSpacing,
    itemSpacing,
    borderWidth,
    minTouchTarget,
    animationDuration,
    cardRadius,
    heroSurface,
    onHeroSurface,
    onHeroMuted,
    secondarySurface,
    subtleBorder,
    accent,
    accentSoft,
    success,
    successSoft,
  ]);
}
