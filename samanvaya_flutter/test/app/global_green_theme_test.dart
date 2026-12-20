import 'dart:math' as math;

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/accessibility_theme_extension.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/app/theme/samanvaya_colors.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/features/blind_assistance/blind_assistance_design_tokens.dart';
import 'package:samanvaya/features/sign_communication/theme/sign_editorial_theme.dart';
import 'package:samanvaya/navigation/app_shell.dart';
import 'package:samanvaya/screens/profile_selection_screen.dart';
import 'package:samanvaya/shared/widgets/samanvaya_logo.dart';

/// Computes WCAG 2.1 contrast ratio between two opaque sRGB colors.
double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Global Green & White Design System', () {
    test(
      'uses exact canonical forest green, sage, ivory, and white tokens',
      () {
        expect(SamanvayaColors.primaryButton, const Color(0xFF224234));
        expect(SamanvayaColors.sage, const Color(0xFF52765E));
        expect(SamanvayaColors.cream, const Color(0xFFE4ECE5));
        expect(SamanvayaColors.ivory, const Color(0xFFF7F4EA));
        expect(SamanvayaColors.card, const Color(0xFFFFFFFF));
        expect(SamanvayaColors.espresso, const Color(0xFF20382C));
        expect(SamanvayaColors.border, const Color(0xFFD4DED4));

        // Shared brand palette stays synchronized.
        expect(SamanvayaBrandPalette.forest, SamanvayaColors.primaryButton);
        expect(SamanvayaBrandPalette.sage, SamanvayaColors.sage);
        expect(SamanvayaBrandPalette.sageSoft, SamanvayaColors.cream);
        expect(SamanvayaBrandPalette.cream, SamanvayaColors.ivory);
        expect(SamanvayaBrandPalette.ivory, SamanvayaColors.card);
        expect(SamanvayaBrandPalette.espresso, SamanvayaColors.espresso);
        expect(SamanvayaBrandPalette.border, SamanvayaColors.border);

        // Module visual tokens stay aligned with the global palette.
        expect(
          SamanvayaDesignTokens.light.primaryButton,
          const Color(0xFF224234),
        );
        expect(SamanvayaDesignTokens.light.card, const Color(0xFFFFFFFF));
        expect(SamanvayaDesignTokens.light.background, const Color(0xFFF7F4EA));
        expect(
          SignEditorialPalette.resolve().buttonPrimary,
          const Color(0xFF224234),
        );
        expect(
          SignEditorialPalette.resolve().cardBackground,
          const Color(0xFFFFFFFF),
        );
      },
    );

    test('meets WCAG AA (>= 4.5:1) contrast across global & module pairs', () {
      final theme = AppTheme.build(brightness: Brightness.light);
      final cs = theme.colorScheme;
      final a11y = theme.extension<AccessibilityThemeExtension>()!;

      // Core global pairs
      expect(
        _contrastRatio(cs.onPrimary, cs.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(cs.onSurface, cs.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(cs.onSurface, cs.surfaceContainerLowest),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(cs.onSurfaceVariant, cs.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(cs.onSurfaceVariant, cs.surfaceContainer),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(a11y.onHeroSurface, a11y.heroSurface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(a11y.onHeroMuted, a11y.heroSurface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(cs.error, cs.surfaceContainerLowest),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(cs.onErrorContainer, cs.errorContainer),
        greaterThanOrEqualTo(4.5),
      );

      // Member 2 Blind Assistance pairs
      const blind = SamanvayaDesignTokens.light;
      expect(
        _contrastRatio(blind.primaryButtonText, blind.primaryButton),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(blind.primaryText, blind.card),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(blind.secondaryText, blind.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(blind.heroText, blind.heroSurface),
        greaterThanOrEqualTo(4.5),
      );

      // Member 3 Sign Communication pairs
      final sign = SignEditorialPalette.resolve();
      expect(
        _contrastRatio(sign.onButtonPrimary, sign.buttonPrimary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(sign.textPrimary, sign.cardBackground),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(sign.textSecondary, sign.background),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(sign.onDarkHeroPrimary, sign.darkHeroSurface),
        greaterThanOrEqualTo(4.5),
      );

      // Dark forest optional theme & safety indicators also stay accessible.
      final dark = AppTheme.build(brightness: Brightness.dark);
      expect(
        _contrastRatio(dark.colorScheme.onPrimary, dark.colorScheme.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(dark.colorScheme.onSurface, dark.colorScheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(
          SamanvayaColors.warningAmber,
          SamanvayaColors.warningAmberSoft,
        ),
        greaterThanOrEqualTo(4.5),
      );
    });

    testWidgets(
      'SamanvayaHomeShell defaults to light green & white theme even when OS prefers dark mode',
      (tester) async {
        final deps = AppDependencies.mock();
        await deps.preferencesService.load();
        await deps.quickPhraseService.load();
        addTearDown(deps.dispose);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(platformBrightness: Brightness.dark),
            child: SamanvayaHomeShell(dependencies: deps),
          ),
        );
        await tester.pumpAndSettle();

        final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(app.themeMode, ThemeMode.light);
        expect(app.theme?.colorScheme.primary, const Color(0xFF224234));
        expect(app.theme?.scaffoldBackgroundColor, const Color(0xFFF7F4EA));
      },
    );

    testWidgets(
      'Profile selection Listen to options button and unselected badges maintain explicit readable light surfaces',
      (tester) async {
        final deps = AppDependencies.mock();
        addTearDown(deps.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(brightness: Brightness.dark),
            home: AssistanceProfileSelectionScreen(
              speechCoordinator: deps.speechCoordinator,
              onContinue: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final listenButton = tester.widget<ButtonStyleButton>(
          find.byKey(const Key('profile_read_guidance_button')),
        );
        final bg = listenButton.style?.backgroundColor?.resolve(const {});
        final fg = listenButton.style?.foregroundColor?.resolve(const {});
        expect(bg, const Color(0xFFFFFFFF));
        expect(fg, const Color(0xFF20382C));
        expect(_contrastRatio(fg!, bg!), greaterThanOrEqualTo(4.5));
      },
    );
  });
}
