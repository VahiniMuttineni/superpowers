// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Feature-local mirror of the **Samanvaya Global UI Design System**
/// (warm ivory, soft cream, dark espresso, muted terracotta/bronze, sage green).
///
/// Kept inside `features/blind_assistance/` so Member 2 never conflicts with
/// Member 4's `lib/app/theme/`. Automatically adapts to dark / high-contrast
/// themes when toggled in Accessibility Preferences.
@immutable
class SamanvayaDesignTokens {
  const SamanvayaDesignTokens({
    required this.isDark,
    required this.background,
    required this.secondaryBackground,
    required this.card,
    required this.primaryText,
    required this.secondaryText,
    required this.eyebrowText,
    required this.primaryButton,
    required this.primaryButtonText,
    required this.heroSurface,
    required this.heroText,
    required this.heroMutedText,
    required this.border,
    required this.accent,
    required this.accentSoft,
    required this.accentInk,
    required this.success,
    required this.successSoft,
    required this.successBorder,
    required this.danger,
    required this.dangerSoft,
    required this.dangerBorder,
  });

  final bool isDark;
  final Color background;
  final Color secondaryBackground;
  final Color card;
  final Color primaryText;
  final Color secondaryText;
  final Color eyebrowText;
  final Color primaryButton;
  final Color primaryButtonText;
  final Color heroSurface;
  final Color heroText;
  final Color heroMutedText;
  final Color border;
  final Color accent;
  final Color accentSoft;
  final Color accentInk;
  final Color success;
  final Color successSoft;
  final Color successBorder;
  final Color danger;
  final Color dangerSoft;
  final Color dangerBorder;

  /// Canonical light palette (warm ivory editorial system).
  static const SamanvayaDesignTokens light = SamanvayaDesignTokens(
    isDark: false,
    background: Color(0xFFF7F4EA),
    secondaryBackground: Color(0xFFEFEBDD),
    card: Color(0xFFFFFEF8),
    primaryText: Color(0xFF29221D),
    // Darkened slightly from #827B70 where body copy requires WCAG AA >= 4.5:1.
    secondaryText: Color(0xFF635C52),
    eyebrowText: Color(0xFF827B70),
    primaryButton: Color(0xFF30251F),
    primaryButtonText: Color(0xFFFFFEF8),
    heroSurface: Color(0xFF29221D),
    heroText: Color(0xFFF7F4EA),
    heroMutedText: Color(0xFFC9C1B3),
    border: Color(0xFFDED8C9),
    accent: Color(0xFFB58B67),
    accentSoft: Color(0xFFF3EAE0),
    accentInk: Color(0xFF6C4B30),
    success: Color(0xFF4F6B52),
    successSoft: Color(0xFFE9F0E8),
    successBorder: Color(0xFFC6D5C5),
    danger: Color(0xFF934230),
    dangerSoft: Color(0xFFF8ECE7),
    dangerBorder: Color(0xFFE4C3B8),
  );

  /// Accessible dark / high-contrast companion palette using the same warm
  /// espresso + ivory + bronze family.
  static const SamanvayaDesignTokens dark = SamanvayaDesignTokens(
    isDark: true,
    background: Color(0xFF1D1814),
    secondaryBackground: Color(0xFF28211C),
    card: Color(0xFF241E19),
    primaryText: Color(0xFFF7F4EA),
    secondaryText: Color(0xFFD2C9BA),
    eyebrowText: Color(0xFFB5AA99),
    primaryButton: Color(0xFFF7F4EA),
    primaryButtonText: Color(0xFF29221D),
    heroSurface: Color(0xFF14100D),
    heroText: Color(0xFFFFFEF8),
    heroMutedText: Color(0xFFC9C1B3),
    border: Color(0xFF4A3F36),
    accent: Color(0xFFC9A07C),
    accentSoft: Color(0xFF3A2E25),
    accentInk: Color(0xFFF3DEC8),
    success: Color(0xFF9AC09C),
    successSoft: Color(0xFF233024),
    successBorder: Color(0xFF435B45),
    danger: Color(0xFFF0A796),
    dangerSoft: Color(0xFF3B221C),
    dangerBorder: Color(0xFF6E3B30),
  );

  static SamanvayaDesignTokens of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  /// Builds a matching [ThemeData] for previews or standalone routes.
  static ThemeData buildTheme({bool highContrastDark = false}) {
    final t = highContrastDark ? dark : light;
    final scheme = ColorScheme(
      brightness: t.isDark ? Brightness.dark : Brightness.light,
      primary: t.primaryButton,
      onPrimary: t.primaryButtonText,
      primaryContainer: t.accentSoft,
      onPrimaryContainer: t.accentInk,
      secondary: t.accent,
      onSecondary: t.primaryButtonText,
      secondaryContainer: t.secondaryBackground,
      onSecondaryContainer: t.primaryText,
      tertiary: t.success,
      onTertiary: t.primaryButtonText,
      tertiaryContainer: t.successSoft,
      onTertiaryContainer: t.success,
      error: t.danger,
      onError: t.primaryButtonText,
      errorContainer: t.dangerSoft,
      onErrorContainer: t.danger,
      surface: t.background,
      onSurface: t.primaryText,
      onSurfaceVariant: t.secondaryText,
      surfaceContainerLowest: t.card,
      surfaceContainerLow: t.card,
      surfaceContainer: t.secondaryBackground,
      surfaceContainerHigh: t.secondaryBackground,
      surfaceContainerHighest: t.secondaryBackground,
      outline: t.border,
      outlineVariant: t.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.background,
      dividerColor: t.border,
      cardTheme: CardThemeData(
        color: t.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: t.border, width: 1),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: t.background,
        foregroundColor: t.primaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: t.primaryButton,
          foregroundColor: t.primaryButtonText,
          elevation: 0,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.1,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.primaryText,
          backgroundColor: t.card,
          side: BorderSide(color: t.border, width: 1),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: t.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: t.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: t.accent, width: 1.5),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: t.border),
        ),
      ),
    );
  }
}

/// Shared small uppercase tracked eyebrow label used across editorial sections.
class EditorialEyebrow extends StatelessWidget {
  const EditorialEyebrow(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    return Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: color ?? t.eyebrowText,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.4,
      ),
    );
  }
}
