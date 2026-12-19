// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'accessibility_theme_extension.dart';

/// Accessible, sensory-friendly theme factory for Samanvaya.
///
/// Built solely from primitive flags so it remains completely independent of
/// Member 1's `PreferencesService` until Stage 1B integration.
abstract final class AppTheme {
  /// Minimum allowed user text scale per database/API contracts.
  static const double minTextScale = 0.8;

  /// Maximum allowed user text scale per database/API contracts.
  static const double maxTextScale = 2.0;

  /// Standard accessible brand seed color.
  static const Color _defaultSeed = Color(0xFF005F73);

  /// Calmer muted seed color used when `sensoryFriendlyMode` is enabled.
  static const Color _sensorySeed = Color(0xFF4A6B6E);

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
    );

    final colorScheme = _buildColorScheme(
      brightness: brightness,
      highContrast: highContrast,
      sensoryFriendlyMode: sensoryFriendlyMode,
    );

    final borderSide = BorderSide(
      color: highContrast ? colorScheme.onSurface : colorScheme.outlineVariant,
      width: extension.borderWidth,
    );

    final focusBorderSide = BorderSide(
      color: colorScheme.primary,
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

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      splashFactory: (reduceMotion || sensoryFriendlyMode)
          ? NoSplash.splashFactory
          : InkRipple.splashFactory,
      pageTransitionsTheme: pageTransitions,
      textTheme: baseTextTheme.apply(
        bodyColor: colorScheme.onSurface,
        displayColor: colorScheme.onSurface,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: highContrast ? 0 : 1,
        centerTitle: false,
        shape: highContrast
            ? Border(
                bottom: BorderSide(
                  color: colorScheme.onSurface,
                  width: extension.borderWidth,
                ),
              )
            : null,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: borderSide,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: borderSide,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: borderSide,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: focusBorderSide,
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: colorScheme.error,
            width: extension.borderWidth,
          ),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: extension.itemSpacing,
          vertical: extension.simplifiedLayout ? 18 : 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: EdgeInsets.symmetric(
            horizontal: extension.simplifiedLayout ? 24 : 20,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: highContrast ? borderSide : BorderSide.none,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: EdgeInsets.symmetric(
            horizontal: extension.simplifiedLayout ? 24 : 20,
            vertical: 12,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: highContrast ? borderSide : BorderSide.none,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: buttonMinSize,
          padding: EdgeInsets.symmetric(
            horizontal: extension.simplifiedLayout ? 24 : 20,
            vertical: 12,
          ),
          side: borderSide,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: buttonMinSize),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: buttonMinSize),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: extension.simplifiedLayout ? 14 : 10,
        contentPadding: EdgeInsets.symmetric(
          horizontal: extension.cardPadding,
          vertical: extension.simplifiedLayout ? 6 : 2,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: highContrast
            ? colorScheme.onSurface
            : colorScheme.outlineVariant,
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

    if (sensoryFriendlyMode) {
      final base = ColorScheme.fromSeed(
        seedColor: _sensorySeed,
        brightness: brightness,
      );
      return brightness == Brightness.dark
          ? base.copyWith(
              surface: const Color(0xFF1A1E1F),
              surfaceContainerLow: const Color(0xFF222728),
              surfaceContainerLowest: const Color(0xFF161A1B),
              primary: const Color(0xFF9BBAC0),
              onPrimary: const Color(0xFF102024),
              outlineVariant: const Color(0xFF455052),
            )
          : base.copyWith(
              surface: const Color(0xFFF5F6F4),
              surfaceContainerLow: const Color(0xFFECEFE9),
              surfaceContainerLowest: const Color(0xFFFAFBFA),
              primary: const Color(0xFF3E6266),
              onPrimary: const Color(0xFFFFFFFF),
              outlineVariant: const Color(0xFFBAC4C2),
            );
    }

    return ColorScheme.fromSeed(
      seedColor: _defaultSeed,
      brightness: brightness,
    );
  }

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
