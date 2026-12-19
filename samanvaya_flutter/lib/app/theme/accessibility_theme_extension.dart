import 'dart:ui' show lerpDouble;

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Shared accessibility and sensory-friendly layout tokens exposed via
/// `Theme.of(context).extension<AccessibilityThemeExtension>()`.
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

  /// Standard layout tokens reflecting current accessibility flags.
  factory AccessibilityThemeExtension.fromFlags({
    required bool sensoryFriendlyMode,
    required bool simplifiedLayout,
    required bool reduceMotion,
    required bool highContrast,
    required double textScale,
  }) {
    final Duration duration;
    if (reduceMotion) {
      duration = Duration.zero;
    } else if (sensoryFriendlyMode) {
      duration = const Duration(milliseconds: 140);
    } else {
      duration = const Duration(milliseconds: 220);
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
        other.animationDuration == animationDuration;
  }

  @override
  int get hashCode => Object.hash(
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
  );
}
