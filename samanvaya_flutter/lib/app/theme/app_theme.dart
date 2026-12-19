// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'accessibility_theme_extension.dart';
import 'samanvaya_colors.dart';

/// Global warm-editorial, accessible, sensory-friendly theme factory for
/// Samanvaya.
///
/// Palette:
/// - Main background: warm ivory (`#F7F4EA`)
/// - Secondary background: soft cream (`#EFEBDD`)
/// - Primary text: dark espresso (`#29221D`)
/// - Secondary text: muted warm grey (`#827B70` / readable `#5D564D`)
/// - Primary buttons: dark brown (`#30251F`)
/// - Card background: `#FFFEF8`
/// - Borders: subtle beige (`#DED8C9`)
/// - Accent: muted terracotta / warm bronze (`#B58B67`)
/// - Success: muted sage green (`#54705B`)
///
/// Preserves uncompromising pure black/white high-contrast modes and full
/// `textScale` clamping (`[0.8, 2.0]`).
abstract final class AppTheme {
  /// Minimum allowed user text scale per database/API contracts.
  static const double minTextScale = 0.8;

  /// Maximum allowed user text scale per database/API contracts.
  static const double maxTextScale = 2.0;

  /// Safely clamps [rawScale] into `[0.8, 2.0]`, falling back to `1.0` for
  /// non-finite values (`NaN`, `infinity`).
  static double clampTextScale(double rawScale) {
    if (!rawScale.isFinite) {
      return 1.0;
    }
    return rawScale.clamp(minTextScale, maxTextScale);
  }

  /// Applies [textScale] and [reduceMotion] to the ambient [MediaQueryData]
  /// for a widget [child].
  static Widget applyAccessibilityMediaQuery({
    required BuildContext context,
    required double textScale,
    required bool reduceMotion,
    required Widget child,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final clampedScale = clampTextScale(textScale);
    final effectiveDisableAnimations =
        mediaQuery.disableAnimations || reduceMotion;

    return MediaQuery(
      data: mediaQuery.copyWith(
        textScaler: TextScaler.linear(clampedScale),
        disableAnimations: effectiveDisableAnimations,
      ),
      child: child,
    );
  }

  /// Builds a complete Material 3 [ThemeData] configured for the given
  /// accessibility flags.
  static ThemeData build({
    Brightness brightness = Brightness.light,
    bool highContrast = false,
    bool sensoryFriendlyMode = false,
    bool simplifiedLayout = false,
    bool reduceMotion = false,
    double textScale = 1.0,
  }) {
    final safeTextScale = clampTextScale(textScale);
    final extension = AccessibilityThemeExtension.fromFlags(
      sensoryFriendlyMode: sensoryFriendlyMode,
      simplifiedLayout: simplifiedLayout,
      reduceMotion: reduceMotion,
      highContrast: highContrast,
      textScale: safeTextScale,
      brightness: brightness,
    );

    final colorScheme = _buildColorScheme(
      brightness: brightness,
      highContrast: highContrast,
      sensoryFriendlyMode: sensoryFriendlyMode,
    );

    final borderSide = BorderSide(
      color: highContrast ? colorScheme.onSurface : extension.subtleBorder,
      width: extension.borderWidth,
    );

    final focusBorderSide = BorderSide(
      color: highContrast ? colorScheme.primary : SamanvayaColors.primaryButton,
      width: highContrast ? 3.0 : 2.0,
    );

    final buttonMinSize = Size(
      extension.minTouchTarget,
      extension.minTouchTarget,
    );

    final pageTransitions = reduceMotion
        ? const PageTransitionsTheme(
            builders: <TargetPlatform, PageTransitionsBuilder>{
              TargetPlatform.android: _InstantPageTransitionsBuilder(),
              TargetPlatform.iOS: _InstantPageTransitionsBuilder(),
              TargetPlatform.linux: _InstantPageTransitionsBuilder(),
              TargetPlatform.macOS: _InstantPageTransitionsBuilder(),
              TargetPlatform.windows: _InstantPageTransitionsBuilder(),
              TargetPlatform.fuchsia: _InstantPageTransitionsBuilder(),
            },
          )
        : const PageTransitionsTheme();

    final baseTextTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
    ).textTheme;

    final editorialTextTheme = baseTextTheme
        .copyWith(
          displayLarge: baseTextTheme.displayLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -1.1,
            height: 1.08,
          ),
          displayMedium: baseTextTheme.displayMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.9,
            height: 1.12,
          ),
          headlineLarge: baseTextTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.7,
            height: 1.15,
          ),
          headlineMedium: baseTextTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            height: 1.2,
          ),
          titleLarge: baseTextTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            height: 1.25,
          ),
          titleMedium: baseTextTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: -0.15,
            height: 1.3,
          ),
          titleSmall: baseTextTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.0,
          ),
          bodyLarge: baseTextTheme.bodyLarge?.copyWith(height: 1.48),
          bodyMedium: baseTextTheme.bodyMedium?.copyWith(height: 1.45),
          bodySmall: baseTextTheme.bodySmall?.copyWith(
            height: 1.4,
            letterSpacing: 0.1,
          ),
          labelLarge: baseTextTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.15,
          ),
          labelMedium: baseTextTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.35,
          ),
          labelSmall: baseTextTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
          ),
        )
        .apply(
          bodyColor: colorScheme.onSurface,
          displayColor: colorScheme.onSurface,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      canvasColor: colorScheme.surface,
      focusColor: colorScheme.primary.withValues(alpha: 0.14),
      hoverColor: colorScheme.primary.withValues(alpha: 0.06),
      splashFactory: (reduceMotion || sensoryFriendlyMode)
          ? NoSplash.splashFactory
          : InkRipple.splashFactory,
      pageTransitionsTheme: pageTransitions,
      textTheme: editorialTextTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: editorialTextTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
        shape: Border(
          bottom: BorderSide(
            color: highContrast
                ? colorScheme.onSurface
                : extension.subtleBorder,
            width: extension.borderWidth,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(extension.cardRadius),
          side: borderSide,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest,
        hintStyle: editorialTextTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        labelStyle: editorialTextTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: borderSide,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: borderSide,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: focusBorderSide,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.error,
            width: extension.borderWidth,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 2.0),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: extension.itemSpacing + 2,
          vertical: extension.simplifiedLayout ? 18 : 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              elevation: 0,
              minimumSize: buttonMinSize,
              padding: EdgeInsets.symmetric(
                horizontal: extension.simplifiedLayout ? 26 : 22,
                vertical: 12,
              ),
              shape: StadiumBorder(
                side: highContrast ? borderSide : BorderSide.none,
              ),
            ).copyWith(
              side: WidgetStateProperty.resolveWith<BorderSide?>((states) {
                if (states.contains(WidgetState.focused)) {
                  return focusBorderSide;
                }
                return highContrast ? borderSide : BorderSide.none;
              }),
            ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              minimumSize: buttonMinSize,
              padding: EdgeInsets.symmetric(
                horizontal: extension.simplifiedLayout ? 26 : 22,
                vertical: 12,
              ),
              shape: StadiumBorder(
                side: highContrast ? borderSide : BorderSide.none,
              ),
            ).copyWith(
              side: WidgetStateProperty.resolveWith<BorderSide?>((states) {
                if (states.contains(WidgetState.focused)) {
                  return focusBorderSide;
                }
                return highContrast ? borderSide : BorderSide.none;
              }),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              backgroundColor: colorScheme.surfaceContainerLowest,
              foregroundColor: colorScheme.onSurface,
              minimumSize: buttonMinSize,
              padding: EdgeInsets.symmetric(
                horizontal: extension.simplifiedLayout ? 24 : 20,
                vertical: 12,
              ),
              side: borderSide,
              shape: const StadiumBorder(),
            ).copyWith(
              side: WidgetStateProperty.resolveWith<BorderSide>((states) {
                if (states.contains(WidgetState.focused)) {
                  return focusBorderSide;
                }
                return borderSide;
              }),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.onSurface,
          minimumSize: buttonMinSize,
          shape: const StadiumBorder(),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: buttonMinSize,
          foregroundColor: colorScheme.onSurface,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        highlightElevation: 0,
        shape: StadiumBorder(
          side: highContrast ? borderSide : BorderSide.none,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: extension.secondarySurface,
        selectedColor: colorScheme.primary,
        disabledColor: colorScheme.surfaceContainerHighest,
        secondarySelectedColor: colorScheme.primary,
        labelStyle: editorialTextTheme.labelMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
        secondaryLabelStyle: editorialTextTheme.labelMedium?.copyWith(
          color: colorScheme.onPrimary,
        ),
        checkmarkColor: colorScheme.onPrimary,
        side: borderSide,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.onPrimary;
          }
          return colorScheme.onSurfaceVariant;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return extension.secondarySurface;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith<Color>((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return highContrast ? colorScheme.onSurface : extension.subtleBorder;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: colorScheme.primary,
        inactiveTrackColor: extension.secondarySurface,
        thumbColor: colorScheme.primary,
        overlayColor: extension.accent.withValues(alpha: 0.18),
        valueIndicatorColor: colorScheme.primary,
        valueIndicatorTextStyle: editorialTextTheme.labelMedium?.copyWith(
          color: colorScheme.onPrimary,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: highContrast ? colorScheme.primary : extension.success,
        linearTrackColor: extension.secondarySurface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: colorScheme.primary,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: colorScheme.onPrimary);
          }
          return IconThemeData(color: colorScheme.onSurfaceVariant);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          if (states.contains(WidgetState.selected)) {
            return editorialTextTheme.labelMedium?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w700,
            );
          }
          return editorialTextTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        elevation: 0,
        indicatorColor: colorScheme.primary,
        selectedIconTheme: IconThemeData(color: colorScheme.onPrimary),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        selectedLabelTextStyle: editorialTextTheme.labelLarge?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: editorialTextTheme.labelLarge?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: borderSide,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          side: borderSide,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: extension.heroSurface,
        contentTextStyle: editorialTextTheme.bodyMedium?.copyWith(
          color: extension.onHeroSurface,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: extension.simplifiedLayout ? 14 : 10,
        contentPadding: EdgeInsets.symmetric(
          horizontal: extension.cardPadding,
          vertical: extension.simplifiedLayout ? 6 : 2,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: highContrast ? colorScheme.onSurface : extension.subtleBorder,
        thickness: extension.borderWidth,
      ),
      extensions: <ThemeExtension<dynamic>>[extension],
    );
  }

  static ColorScheme _buildColorScheme({
    required Brightness brightness,
    required bool highContrast,
    required bool sensoryFriendlyMode,
  }) {
    if (highContrast) {
      return brightness == Brightness.dark
          ? _highContrastDarkScheme
          : _highContrastLightScheme;
    }

    if (brightness == Brightness.dark) {
      return _editorialDarkScheme;
    }

    if (sensoryFriendlyMode) {
      return _sensoryLightScheme;
    }

    return _editorialLightScheme;
  }

  static const ColorScheme _editorialLightScheme = ColorScheme.light(
    primary: SamanvayaColors.primaryButton,
    onPrimary: SamanvayaColors.card,
    primaryContainer: SamanvayaColors.bronzeSoft,
    onPrimaryContainer: SamanvayaColors.espresso,
    secondary: SamanvayaColors.sage,
    onSecondary: SamanvayaColors.card,
    secondaryContainer: SamanvayaColors.sageSoft,
    onSecondaryContainer: SamanvayaColors.sageDark,
    tertiary: SamanvayaColors.bronze,
    onTertiary: SamanvayaColors.card,
    tertiaryContainer: SamanvayaColors.cream,
    onTertiaryContainer: SamanvayaColors.espresso,
    error: SamanvayaColors.errorWarm,
    onError: SamanvayaColors.card,
    errorContainer: SamanvayaColors.errorWarmSoft,
    onErrorContainer: SamanvayaColors.errorWarmDark,
    surface: SamanvayaColors.ivory,
    onSurface: SamanvayaColors.espresso,
    surfaceContainerLowest: SamanvayaColors.card,
    surfaceContainerLow: SamanvayaColors.card,
    surfaceContainer: SamanvayaColors.cream,
    surfaceContainerHigh: SamanvayaColors.cream,
    surfaceContainerHighest: SamanvayaColors.cream,
    onSurfaceVariant: SamanvayaColors.warmGreyReadable,
    outline: SamanvayaColors.warmGrey,
    outlineVariant: SamanvayaColors.border,
  );

  static const ColorScheme _sensoryLightScheme = ColorScheme.light(
    primary: Color(0xFF2F4C3F),
    onPrimary: SamanvayaColors.sensoryCard,
    primaryContainer: SamanvayaColors.sensoryCream,
    onPrimaryContainer: SamanvayaColors.espresso,
    secondary: Color(0xFF4A6E56),
    onSecondary: SamanvayaColors.sensoryCard,
    secondaryContainer: SamanvayaColors.sensoryCream,
    onSecondaryContainer: SamanvayaColors.espresso,
    tertiary: Color(0xFF52765E),
    onTertiary: SamanvayaColors.sensoryCard,
    tertiaryContainer: SamanvayaColors.sensoryCream,
    onTertiaryContainer: SamanvayaColors.espresso,
    error: SamanvayaColors.errorWarm,
    onError: SamanvayaColors.sensoryCard,
    errorContainer: SamanvayaColors.errorWarmSoft,
    onErrorContainer: SamanvayaColors.errorWarmDark,
    surface: SamanvayaColors.sensoryIvory,
    onSurface: SamanvayaColors.espresso,
    surfaceContainerLowest: SamanvayaColors.card,
    surfaceContainerLow: SamanvayaColors.sensoryCard,
    surfaceContainer: SamanvayaColors.sensoryCream,
    surfaceContainerHigh: SamanvayaColors.sensoryCream,
    surfaceContainerHighest: SamanvayaColors.sensoryCream,
    onSurfaceVariant: SamanvayaColors.warmGreyReadable,
    outline: SamanvayaColors.sage,
    outlineVariant: SamanvayaColors.sensoryBorder,
  );

  static const ColorScheme _editorialDarkScheme = ColorScheme.dark(
    primary: SamanvayaColors.darkSage,
    onPrimary: SamanvayaColors.darkBackground,
    primaryContainer: SamanvayaColors.heroDarkElevated,
    onPrimaryContainer: SamanvayaColors.heroInk,
    secondary: SamanvayaColors.darkSage,
    onSecondary: SamanvayaColors.darkBackground,
    secondaryContainer: SamanvayaColors.darkSageSoft,
    onSecondaryContainer: SamanvayaColors.darkSage,
    tertiary: SamanvayaColors.darkSage,
    onTertiary: SamanvayaColors.darkBackground,
    tertiaryContainer: SamanvayaColors.darkSurface,
    onTertiaryContainer: SamanvayaColors.darkInk,
    error: SamanvayaColors.darkError,
    onError: Color(0xFF3A130D),
    errorContainer: SamanvayaColors.darkErrorSoft,
    onErrorContainer: SamanvayaColors.darkError,
    surface: SamanvayaColors.darkBackground,
    onSurface: SamanvayaColors.darkInk,
    surfaceContainerLowest: SamanvayaColors.darkCard,
    surfaceContainerLow: SamanvayaColors.darkCard,
    surfaceContainer: SamanvayaColors.darkSurface,
    surfaceContainerHigh: SamanvayaColors.darkSurface,
    surfaceContainerHighest: SamanvayaColors.heroDarkElevated,
    onSurfaceVariant: SamanvayaColors.darkMuted,
    outline: SamanvayaColors.darkMuted,
    outlineVariant: SamanvayaColors.darkBorder,
  );

  static const ColorScheme _highContrastLightScheme = ColorScheme.light(
    primary: Color(0xFF000000),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF1A1A1A),
    onPrimaryContainer: Color(0xFFFFFFFF),
    secondary: Color(0xFF003B73),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE6F0FA),
    onSecondaryContainer: Color(0xFF001D3D),
    error: Color(0xFF8B0000),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFE5E5),
    onErrorContainer: Color(0xFF4A0000),
    surface: Color(0xFFFFFFFF),
    onSurface: Color(0xFF000000),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF4F4F4),
    surfaceContainer: Color(0xFFEEEEEE),
    surfaceContainerHigh: Color(0xFFE8E8E8),
    surfaceContainerHighest: Color(0xFFE0E0E0),
    onSurfaceVariant: Color(0xFF111111),
    outline: Color(0xFF000000),
    outlineVariant: Color(0xFF000000),
  );

  static const ColorScheme _highContrastDarkScheme = ColorScheme.dark(
    primary: Color(0xFFFFFFFF),
    onPrimary: Color(0xFF000000),
    primaryContainer: Color(0xFFE6E6E6),
    onPrimaryContainer: Color(0xFF000000),
    secondary: Color(0xFFFFE066),
    onSecondary: Color(0xFF000000),
    secondaryContainer: Color(0xFF332B00),
    onSecondaryContainer: Color(0xFFFFF3B0),
    error: Color(0xFFFF8A80),
    onError: Color(0xFF000000),
    errorContainer: Color(0xFF4D0000),
    onErrorContainer: Color(0xFFFFD6D6),
    surface: Color(0xFF000000),
    onSurface: Color(0xFFFFFFFF),
    surfaceContainerLowest: Color(0xFF000000),
    surfaceContainerLow: Color(0xFF121212),
    surfaceContainer: Color(0xFF1A1A1A),
    surfaceContainerHigh: Color(0xFF202020),
    surfaceContainerHighest: Color(0xFF262626),
    onSurfaceVariant: Color(0xFFF0F0F0),
    outline: Color(0xFFFFFFFF),
    outlineVariant: Color(0xFFFFFFFF),
  );
}

class _InstantPageTransitionsBuilder extends PageTransitionsBuilder {
  const _InstantPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}
