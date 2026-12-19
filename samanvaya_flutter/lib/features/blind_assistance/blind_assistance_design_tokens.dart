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

  /// Canonical light palette (global forest green, sage green & white system).
  static const SamanvayaDesignTokens light = SamanvayaDesignTokens(
    isDark: false,
    background: Color(0xFFF7F4EA),
    secondaryBackground: Color(0xFFE4ECE5),
    card: Color(0xFFFFFFFF),
    primaryText: Color(0xFF20382C),
    // Sage-slate ensuring >= 5.5:1 WCAG AA/AAA body contrast on white/ivory/soft green.
    secondaryText: Color(0xFF486153),
    eyebrowText: Color(0xFF52765E),
    primaryButton: Color(0xFF224234),
    primaryButtonText: Color(0xFFFFFFFF),
    heroSurface: Color(0xFF224234),
    heroText: Color(0xFFFFFFFF),
    heroMutedText: Color(0xFFDCE8DF),
    border: Color(0xFFD4DED4),
    accent: Color(0xFF52765E),
    accentSoft: Color(0xFFE4ECE5),
    accentInk: Color(0xFF20382C),
    success: Color(0xFF2E6B47),
    successSoft: Color(0xFFE4ECE5),
    successBorder: Color(0xFFBACFBF),
    danger: Color(0xFF9B2C2C),
    dangerSoft: Color(0xFFFDECEC),
    dangerBorder: Color(0xFFE5BABA),
  );

  /// Accessible dark companion palette using calm deep forest green tones.
  static const SamanvayaDesignTokens dark = SamanvayaDesignTokens(
    isDark: true,
    background: Color(0xFF101A15),
    secondaryBackground: Color(0xFF16241D),
    card: Color(0xFF1D2F26),
    primaryText: Color(0xFFF3F7F4),
    secondaryText: Color(0xFFC2D4C8),
    eyebrowText: Color(0xFF9CC5A8),
    primaryButton: Color(0xFF9CC5A8),
    primaryButtonText: Color(0xFF101A15),
    heroSurface: Color(0xFF16241D),
    heroText: Color(0xFFFFFFFF),
    heroMutedText: Color(0xFFC2D4C8),
    border: Color(0xFF2E4539),
    accent: Color(0xFF9CC5A8),
    accentSoft: Color(0xFF1E3629),
    accentInk: Color(0xFFE4ECE5),
    success: Color(0xFF9CC5A8),
    successSoft: Color(0xFF1E3629),
    successBorder: Color(0xFF3A5C48),
    danger: Color(0xFFF4A3A3),
    dangerSoft: Color(0xFF471F1F),
    dangerBorder: Color(0xFF7A3B3B),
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
