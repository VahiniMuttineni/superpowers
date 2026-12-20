// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/routes/app_routes.dart';
import 'package:samanvaya/app/theme/accessibility_theme_extension.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/app/theme/samanvaya_colors.dart';

void main() {
  group('AppRoutes', () {
    test('exposes all documented Samanvaya route paths', () {
      expect(AppRoutes.home, '/');
      expect(AppRoutes.signIn, '/sign-in');
      expect(AppRoutes.blindAssistance, '/blind-assistance');
      expect(AppRoutes.signCommunication, '/sign-communication');
      expect(AppRoutes.liveCaptions, '/live-captions');
      expect(AppRoutes.textToSign, '/text-to-sign');
      expect(AppRoutes.environmental, '/environmental');
      expect(AppRoutes.accessibility, '/accessibility');
      expect(AppRoutes.accessibilityPreferences, '/accessibility/preferences');
      expect(AppRoutes.quickPhrases, '/accessibility/aac');
      expect(AppRoutes.visualSchedules, '/accessibility/schedules');
      expect(AppRoutes.all.length, 11);
      expect(AppRoutes.all.toSet().length, 11);
    });
  });

  group('AccessibilityThemeExtension', () {
    test('derives expected tokens for standard and enhanced flags', () {
      final standard = AccessibilityThemeExtension.fromFlags(
        sensoryFriendlyMode: false,
        simplifiedLayout: false,
        reduceMotion: false,
        highContrast: false,
        textScale: 1.0,
      );
      expect(standard.pagePadding, 16.0);
      expect(standard.borderWidth, 1.0);
      expect(standard.minTouchTarget, 48.0);
      expect(standard.animationDuration, const Duration(milliseconds: 220));

      final enhanced = AccessibilityThemeExtension.fromFlags(
        sensoryFriendlyMode: true,
        simplifiedLayout: true,
        reduceMotion: true,
        highContrast: true,
        textScale: 1.6,
      );
      expect(enhanced.pagePadding, 24.0);
      expect(enhanced.cardPadding, 24.0);
      expect(enhanced.borderWidth, 2.0);
      expect(enhanced.minTouchTarget, 56.0);
      expect(enhanced.animationDuration, Duration.zero);
      expect(enhanced.textScale, 1.6);
    });

    test('supports copyWith, equality, and lerp', () {
      final a = AccessibilityThemeExtension.fromFlags(
        sensoryFriendlyMode: false,
        simplifiedLayout: false,
        reduceMotion: false,
        highContrast: false,
        textScale: 1.0,
      );
      final b = a.copyWith(
        simplifiedLayout: true,
        pagePadding: 24.0,
        textScale: 2.0,
      );

      expect(a == a.copyWith(), isTrue);
      expect(a.hashCode, a.copyWith().hashCode);
      expect(a == b, isFalse);

      final mid = a.lerp(b, 0.5);
      expect(mid.pagePadding, 20.0);
      expect(mid.textScale, 1.5);
      expect(mid.simplifiedLayout, isTrue);
      expect(a.lerp(null, 0.5), a);
    });
  });

  group('AppTheme', () {
    test('clamps textScale safely including non-finite values', () {
      expect(AppTheme.clampTextScale(0.2), AppTheme.minTextScale);
      expect(AppTheme.clampTextScale(1.35), 1.35);
      expect(AppTheme.clampTextScale(4.0), AppTheme.maxTextScale);
      expect(AppTheme.clampTextScale(double.nan), 1.0);
      expect(AppTheme.clampTextScale(double.infinity), 1.0);
      expect(AppTheme.clampTextScale(double.negativeInfinity), 1.0);
    });

    test('builds high-contrast light and dark themes', () {
      final light = AppTheme.build(
        brightness: Brightness.light,
        highContrast: true,
      );
      expect(light.colorScheme.surface, Colors.white);
      expect(light.colorScheme.onSurface, Colors.black);
      expect(
        light.extension<AccessibilityThemeExtension>()!.borderWidth,
        2.0,
      );

      final dark = AppTheme.build(
        brightness: Brightness.dark,
        highContrast: true,
      );
      expect(dark.colorScheme.surface, Colors.black);
      expect(dark.colorScheme.onSurface, Colors.white);
    });

    test('builds warm editorial light palette tokens', () {
      final theme = AppTheme.build();
      final a11y = theme.extension<AccessibilityThemeExtension>()!;

      expect(theme.scaffoldBackgroundColor, SamanvayaColors.ivory);
      expect(theme.colorScheme.surface, SamanvayaColors.ivory);
      expect(theme.colorScheme.onSurface, SamanvayaColors.espresso);
      expect(theme.colorScheme.primary, SamanvayaColors.primaryButton);
      expect(theme.colorScheme.surfaceContainerLow, SamanvayaColors.card);
      expect(a11y.secondarySurface, SamanvayaColors.cream);
      expect(a11y.subtleBorder, SamanvayaColors.border);
      expect(a11y.accent, SamanvayaColors.bronze);
      expect(a11y.success, SamanvayaColors.sage);
      expect(a11y.heroSurface, SamanvayaColors.heroDark);
    });

    test('builds sensory-friendly and reduce-motion themes', () {
      final sensory = AppTheme.build(sensoryFriendlyMode: true);
      expect(sensory.splashFactory, NoSplash.splashFactory);
      expect(
        sensory.extension<AccessibilityThemeExtension>()!.animationDuration,
        const Duration(milliseconds: 140),
      );

      final reduced = AppTheme.build(reduceMotion: true);
      expect(reduced.splashFactory, NoSplash.splashFactory);
      expect(
        reduced.extension<AccessibilityThemeExtension>()!.animationDuration,
        Duration.zero,
      );
    });

    testWidgets('applyAccessibilityMediaQuery clamps textScaler and motion', (
      tester,
    ) async {
      late MediaQueryData captured;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(textScale: 3.0, reduceMotion: true),
          home: Builder(
            builder: (context) => AppTheme.applyAccessibilityMediaQuery(
              context: context,
              textScale: 3.0,
              reduceMotion: true,
              child: Builder(
                builder: (innerContext) {
                  captured = MediaQuery.of(innerContext);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      expect(captured.textScaler.scale(10), 20.0);
      expect(captured.disableAnimations, isTrue);
    });
  });
}
