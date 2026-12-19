// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/sign_communication_config.dart';

/// Named Tripmind-inspired warm editorial design tokens for Member 3's
/// Deaf & Sign Communication module.
///
/// Honors accessibility precedence:
/// - Default: Warm Ivory (`#F7F4EA`), Soft Cream (`#EFEBDD`), Card Ivory
///   (`#FFFEF8`), Dark Espresso (`#29221D` / `#30251F`), Muted Warm Grey
///   (`#827B70`), Subtle Beige (`#DED8C9`), Warm Bronze (`#B58B67`), and Muted
///   Sage Green (`#5D7A5C`).
/// - Sensory-Friendly (`sensoryFriendlyMode == true`): Softens card/surface
///   contrast slightly and slows/quiets interactive feedback.
/// - High Contrast (`highContrast == true`): Overrides surfaces and borders to
///   WCAG `#FFFFFF`/`#000000` (or `#000000`/`#FFFFFF` in dark mode).
@immutable
class SignEditorialPalette {
  const SignEditorialPalette({
    required this.brightness,
    required this.highContrast,
    required this.sensoryFriendlyMode,
    required this.simplifiedLayout,
    required this.reduceMotion,
    required this.background,
    required this.secondaryBackground,
    required this.cardBackground,
    required this.darkHeroSurface,
    required this.darkHeroDivider,
    required this.onDarkHeroPrimary,
    required this.onDarkHeroSecondary,
    required this.textPrimary,
    required this.textSecondary,
    required this.buttonPrimary,
    required this.buttonPrimaryHover,
    required this.onButtonPrimary,
    required this.border,
    required this.focusBorder,
    required this.accent,
    required this.accentSurface,
    required this.accentBorder,
    required this.onAccentSurface,
    required this.successAccent,
    required this.successSurface,
    required this.successBorder,
    required this.onSuccessSurface,
    required this.errorAccent,
    required this.errorSurface,
    required this.errorBorder,
    required this.onErrorSurface,
    required this.borderWidth,
    required this.minTouchTarget,
    required this.pagePadding,
    required this.cardPadding,
    required this.sectionSpacing,
    required this.itemSpacing,
    required this.animationDuration,
  });

  // Core Tripmind editorial palette hex constants.
  static const Color warmIvory = Color(0xFFF7F4EA);
  static const Color softCream = Color(0xFFEFEBDD);
  static const Color cardIvory = Color(0xFFFFFEF8);
  static const Color sensoryCardIvory = Color(0xFFFAF8F0);
  static const Color darkEspresso = Color(0xFF29221D);
  static const Color mutedWarmGrey = Color(0xFF827B70);
  static const Color primaryButtonBrown = Color(0xFF30251F);
  static const Color primaryButtonHover = Color(0xFF43352D);
  static const Color subtleBeige = Color(0xFFDED8C9);
  static const Color warmBronze = Color(0xFFB58B67);
  static const Color mutedSageGreen = Color(0xFF5D7A5C);

  static const double radiusCard = 18;
  static const double radiusStage = 16;
  static const double radiusInput = 12;
  static const double radiusPill = 999;

  final Brightness brightness;
  final bool highContrast;
  final bool sensoryFriendlyMode;
  final bool simplifiedLayout;
  final bool reduceMotion;

  final Color background;
  final Color secondaryBackground;
  final Color cardBackground;
  final Color darkHeroSurface;
  final Color darkHeroDivider;
  final Color onDarkHeroPrimary;
  final Color onDarkHeroSecondary;
  final Color textPrimary;
  final Color textSecondary;
  final Color buttonPrimary;
  final Color buttonPrimaryHover;
  final Color onButtonPrimary;
  final Color border;
  final Color focusBorder;
  final Color accent;
  final Color accentSurface;
  final Color accentBorder;
  final Color onAccentSurface;
  final Color successAccent;
  final Color successSurface;
  final Color successBorder;
  final Color onSuccessSurface;
  final Color errorAccent;
  final Color errorSurface;
  final Color errorBorder;
  final Color onErrorSurface;
  final double borderWidth;
  final double minTouchTarget;
  final double pagePadding;
  final double cardPadding;
  final double sectionSpacing;
  final double itemSpacing;
  final Duration animationDuration;

  /// Resolves the active palette from [config] and [brightness].
  factory SignEditorialPalette.resolve({
    SignCommunicationConfig config = const SignCommunicationConfig(),
    Brightness brightness = Brightness.light,
  }) {
    final pagePadding = config.simplifiedLayout ? 24.0 : 18.0;
    final cardPadding = config.simplifiedLayout ? 22.0 : 18.0;
    final sectionSpacing = config.simplifiedLayout ? 24.0 : 18.0;
    final itemSpacing = config.simplifiedLayout ? 14.0 : 10.0;
    final borderWidth = config.highContrast ? 2.0 : 1.0;
    final minTouchTarget = config.simplifiedLayout ? 54.0 : 48.0;
    final animationDuration = config.reduceMotion
        ? Duration.zero
        : config.sensoryFriendlyMode
        ? const Duration(milliseconds: 140)
        : const Duration(milliseconds: 200);

    if (config.highContrast) {
      final isDark = brightness == Brightness.dark;
      final bg = isDark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
      final secondary = isDark
          ? const Color(0xFF141414)
          : const Color(0xFFF3F3F3);
      final fg = isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
      final muted = isDark ? const Color(0xFFE6E6E6) : const Color(0xFF1A1A1A);
      final err = isDark ? const Color(0xFFFF8A80) : const Color(0xFF8B0000);
      final errSurface = isDark
          ? const Color(0xFF330000)
          : const Color(0xFFFFECEC);
      return SignEditorialPalette(
        brightness: brightness,
        highContrast: true,
        sensoryFriendlyMode: config.sensoryFriendlyMode,
        simplifiedLayout: config.simplifiedLayout,
        reduceMotion: config.reduceMotion,
        background: bg,
        secondaryBackground: secondary,
        cardBackground: bg,
        darkHeroSurface: fg,
        darkHeroDivider: muted.withAlpha(90),
        onDarkHeroPrimary: bg,
        onDarkHeroSecondary: bg.withAlpha(225),
        textPrimary: fg,
        textSecondary: muted,
        buttonPrimary: fg,
        buttonPrimaryHover: muted,
        onButtonPrimary: bg,
        border: fg,
        focusBorder: fg,
        accent: fg,
        accentSurface: bg,
        accentBorder: fg,
        onAccentSurface: fg,
        successAccent: fg,
        successSurface: bg,
        successBorder: fg,
        onSuccessSurface: fg,
        errorAccent: err,
        errorSurface: errSurface,
        errorBorder: fg,
        onErrorSurface: fg,
        borderWidth: borderWidth,
        minTouchTarget: minTouchTarget,
        pagePadding: pagePadding,
        cardPadding: cardPadding,
        sectionSpacing: sectionSpacing,
        itemSpacing: itemSpacing,
        animationDuration: animationDuration,
      );
    }

    if (brightness == Brightness.dark) {
      return SignEditorialPalette(
        brightness: Brightness.dark,
        highContrast: false,
        sensoryFriendlyMode: config.sensoryFriendlyMode,
        simplifiedLayout: config.simplifiedLayout,
        reduceMotion: config.reduceMotion,
        background: const Color(0xFF1C1714),
        secondaryBackground: const Color(0xFF251F1B),
        cardBackground: const Color(0xFF2B241F),
        darkHeroSurface: const Color(0xFF14100E),
        darkHeroDivider: const Color(0xFF423730),
        onDarkHeroPrimary: warmIvory,
        onDarkHeroSecondary: const Color(0xFFC8C0B4),
        textPrimary: warmIvory,
        textSecondary: const Color(0xFFB5ACA0),
        buttonPrimary: const Color(0xFFEFEBDD),
        buttonPrimaryHover: const Color(0xFFDCD5C4),
        onButtonPrimary: darkEspresso,
        border: const Color(0xFF443931),
        focusBorder: warmBronze,
        accent: const Color(0xFFCBA37F),
        accentSurface: const Color(0xFF332820),
        accentBorder: const Color(0xFF6B533F),
        onAccentSurface: const Color(0xFFF3DEC7),
        successAccent: const Color(0xFF8AA888),
        successSurface: const Color(0xFF222B21),
        successBorder: const Color(0xFF445743),
        onSuccessSurface: const Color(0xFFD8E6D6),
        errorAccent: const Color(0xFFE08B7B),
        errorSurface: const Color(0xFF34211E),
        errorBorder: const Color(0xFF6F423A),
        onErrorSurface: const Color(0xFFF9D7D0),
        borderWidth: borderWidth,
        minTouchTarget: minTouchTarget,
        pagePadding: pagePadding,
        cardPadding: cardPadding,
        sectionSpacing: sectionSpacing,
        itemSpacing: itemSpacing,
        animationDuration: animationDuration,
      );
    }

    final calm = config.sensoryFriendlyMode;
    return SignEditorialPalette(
      brightness: Brightness.light,
      highContrast: false,
      sensoryFriendlyMode: config.sensoryFriendlyMode,
      simplifiedLayout: config.simplifiedLayout,
      reduceMotion: config.reduceMotion,
      background: calm ? const Color(0xFFF5F2E8) : warmIvory,
      secondaryBackground: calm ? const Color(0xFFECE8DA) : softCream,
      cardBackground: calm ? sensoryCardIvory : cardIvory,
      darkHeroSurface: const Color(0xFF251E19),
      darkHeroDivider: const Color(0xFF423730),
      onDarkHeroPrimary: warmIvory,
      onDarkHeroSecondary: const Color(0xFFC5BCB0),
      textPrimary: darkEspresso,
      textSecondary: mutedWarmGrey,
      buttonPrimary: primaryButtonBrown,
      buttonPrimaryHover: primaryButtonHover,
      onButtonPrimary: cardIvory,
      border: subtleBeige,
      focusBorder: calm ? const Color(0xFF9F7E61) : warmBronze,
      accent: calm ? const Color(0xFF9F7E61) : warmBronze,
      accentSurface: const Color(0xFFF6EFE4),
      accentBorder: const Color(0xFFDECAAF),
      onAccentSurface: const Color(0xFF614021),
      successAccent: calm ? const Color(0xFF677E66) : mutedSageGreen,
      successSurface: const Color(0xFFEDF2EB),
      successBorder: const Color(0xFFC9D6C5),
      onSuccessSurface: const Color(0xFF334A33),
      errorAccent: const Color(0xFF9B483A),
      errorSurface: const Color(0xFFF7ECE9),
      errorBorder: const Color(0xFFDFC0B9),
      onErrorSurface: const Color(0xFF682C21),
      borderWidth: borderWidth,
      minTouchTarget: minTouchTarget,
      pagePadding: pagePadding,
      cardPadding: cardPadding,
      sectionSpacing: sectionSpacing,
      itemSpacing: itemSpacing,
      animationDuration: animationDuration,
    );
  }

  /// Resolves a palette by reading the nearest [Theme.of(context)] and optional
  /// accessibility flags when widgets are used standalone.
  static SignEditorialPalette maybeFromContext(
    BuildContext context, {
    bool highContrast = false,
    bool sensoryFriendlyMode = false,
    bool reduceMotion = false,
  }) {
    final theme = Theme.of(context);
    return SignEditorialPalette.resolve(
      brightness: theme.brightness,
      config: SignCommunicationConfig(
        highContrast: highContrast,
        sensoryFriendlyMode: sensoryFriendlyMode,
        reduceMotion: reduceMotion,
      ),
    );
  }
}

/// Scoped Material 3 theme aligning all Flutter controls inside Member 3
/// with the Tripmind editorial aesthetic while preserving offline safety and
/// accessibility settings.
abstract final class SignEditorialTheme {
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextStyle eyebrowStyle(SignEditorialPalette palette, double scale) {
    return TextStyle(
      fontSize: 10.5 * scale,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.5,
      color: palette.textSecondary,
    );
  }

  static TextStyle displayHeadingStyle(
    SignEditorialPalette palette,
    double scale, {
    double size = 24,
  }) {
    return TextStyle(
      fontSize: size * scale,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
      height: 1.12,
      color: palette.textPrimary,
    );
  }

  static TextStyle sectionTitleStyle(
    SignEditorialPalette palette,
    double scale, {
    double size = 18,
  }) {
    return TextStyle(
      fontSize: size * scale,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.25,
      height: 1.2,
      color: palette.textPrimary,
    );
  }

  static TextStyle bodyMutedStyle(
    SignEditorialPalette palette,
    double scale, {
    double size = 13.5,
  }) {
    return TextStyle(
      fontSize: size * scale,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: palette.textSecondary,
    );
  }

  static ThemeData build({
    required SignCommunicationConfig config,
    Brightness brightness = Brightness.light,
    ThemeData? baseTheme,
  }) {
    final palette = SignEditorialPalette.resolve(
      config: config,
      brightness: brightness,
    );
    final resolvedBase =
        baseTheme ?? ThemeData(useMaterial3: true, brightness: brightness);
    final buttonLabelStyle = resolvedBase.textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
    );

    final colorScheme = brightness == Brightness.dark
        ? ColorScheme.dark(
            primary: palette.buttonPrimary,
            onPrimary: palette.onButtonPrimary,
            primaryContainer: palette.darkHeroSurface,
            onPrimaryContainer: palette.onDarkHeroPrimary,
            secondary: palette.accent,
            onSecondary: palette.onButtonPrimary,
            secondaryContainer: palette.secondaryBackground,
            onSecondaryContainer: palette.textPrimary,
            tertiary: palette.accent,
            onTertiary: palette.onButtonPrimary,
            tertiaryContainer: palette.accentSurface,
            onTertiaryContainer: palette.onAccentSurface,
            error: palette.errorAccent,
            onError: palette.onButtonPrimary,
            errorContainer: palette.errorSurface,
            onErrorContainer: palette.onErrorSurface,
            surface: palette.background,
            onSurface: palette.textPrimary,
            surfaceContainerLowest: palette.cardBackground,
            surfaceContainerLow: palette.cardBackground,
            surfaceContainer: palette.secondaryBackground,
            surfaceContainerHigh: palette.secondaryBackground,
            surfaceContainerHighest: palette.secondaryBackground,
            onSurfaceVariant: palette.textSecondary,
            outline: palette.border,
            outlineVariant: palette.border,
          )
        : ColorScheme.light(
            primary: palette.buttonPrimary,
            onPrimary: palette.onButtonPrimary,
            primaryContainer: palette.secondaryBackground,
            onPrimaryContainer: palette.textPrimary,
            secondary: palette.accent,
            onSecondary: palette.cardBackground,
            secondaryContainer: palette.secondaryBackground,
            onSecondaryContainer: palette.textPrimary,
            tertiary: palette.accent,
            onTertiary: palette.cardBackground,
            tertiaryContainer: palette.accentSurface,
            onTertiaryContainer: palette.onAccentSurface,
            error: palette.errorAccent,
            onError: palette.cardBackground,
            errorContainer: palette.errorSurface,
            onErrorContainer: palette.onErrorSurface,
            surface: palette.background,
            onSurface: palette.textPrimary,
            surfaceContainerLowest: palette.cardBackground,
            surfaceContainerLow: palette.cardBackground,
            surfaceContainer: palette.secondaryBackground,
            surfaceContainerHigh: palette.secondaryBackground,
            surfaceContainerHighest: palette.secondaryBackground,
            onSurfaceVariant: palette.textSecondary,
            outline: palette.border,
            outlineVariant: palette.border,
          );

    final borderSide = BorderSide(
      color: palette.border,
      width: palette.borderWidth,
    );
    final focusSide = BorderSide(
      color: palette.focusBorder,
      width: config.highContrast ? 2.5 : 1.5,
    );
    final buttonMinSize = Size(108, palette.minTouchTarget);
    final buttonPadding = EdgeInsets.symmetric(
      horizontal: config.simplifiedLayout ? 22 : 18,
      vertical: 12,
    );
    const pillShape = StadiumBorder();

    return resolvedBase.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      splashFactory: (config.reduceMotion || config.sensoryFriendlyMode)
          ? NoSplash.splashFactory
          : InkRipple.splashFactory,
      textTheme: resolvedBase.textTheme.apply(
        bodyColor: palette.textPrimary,
        displayColor: palette.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: palette.cardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusCard),
          side: borderSide,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: config.highContrast
            ? palette.cardBackground
            : palette.background,
        labelStyle: TextStyle(
          color: palette.textSecondary,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: TextStyle(color: palette.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
          borderSide: borderSide,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
          borderSide: borderSide,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
          borderSide: focusSide,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
          borderSide: BorderSide(
            color: palette.errorAccent,
            width: palette.borderWidth,
          ),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: config.simplifiedLayout ? 16 : 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: palette.buttonPrimary,
              foregroundColor: palette.onButtonPrimary,
              disabledBackgroundColor: palette.secondaryBackground,
              disabledForegroundColor: palette.textSecondary,
              minimumSize: buttonMinSize,
              padding: buttonPadding,
              shape: pillShape,
              elevation: 0,
              textStyle: buttonLabelStyle,
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.disabled)) {
                  return palette.secondaryBackground;
                }
                if (states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.focused)) {
                  return palette.buttonPrimaryHover;
                }
                return palette.buttonPrimary;
              }),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              backgroundColor: palette.cardBackground,
              foregroundColor: palette.textPrimary,
              disabledForegroundColor: palette.textSecondary,
              minimumSize: buttonMinSize,
              padding: buttonPadding,
              shape: pillShape,
              side: borderSide,
              textStyle: buttonLabelStyle,
            ).copyWith(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.focused)) {
                  return palette.secondaryBackground;
                }
                return palette.cardBackground;
              }),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.textPrimary,
          minimumSize: Size(64, palette.minTouchTarget),
          shape: pillShape,
          textStyle: buttonLabelStyle,
        ),
      ),
      chipTheme: resolvedBase.chipTheme.copyWith(
        backgroundColor: palette.background,
        disabledColor: palette.secondaryBackground,
        selectedColor: palette.buttonPrimary,
        secondarySelectedColor: palette.buttonPrimary,
        side: borderSide,
        shape: const StadiumBorder(),
        labelStyle: resolvedBase.textTheme.labelLarge?.copyWith(
          color: palette.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        iconTheme: IconThemeData(color: palette.textSecondary, size: 16),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onButtonPrimary;
          }
          return palette.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.buttonPrimary;
          }
          return palette.secondaryBackground;
        }),
        trackOutlineColor: WidgetStatePropertyAll(palette.border),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: config.highContrast ? palette.textPrimary : palette.accent,
        linearTrackColor: palette.secondaryBackground,
        circularTrackColor: palette.secondaryBackground,
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: palette.borderWidth,
      ),
    );
  }
}
