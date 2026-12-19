// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/environmental_alert.dart';

/// Accessible banner for deterministic environmental advisories.
///
/// Always pairs icons and explicit text labels with color so meaning is never
/// conveyed by color alone.
class EnvironmentalAlertBanner extends StatelessWidget {
  const EnvironmentalAlertBanner({
    super.key,
    required this.alert,
    this.sensoryFriendlyMode = false,
  });

  final EnvironmentalAlert alert;
  final bool sensoryFriendlyMode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);

    final (
      IconData icon,
      String severityLabel,
      Color background,
      Color foreground,
      Color border,
    ) = switch (alert.severity) {
      EnvironmentalAlertSeverity.warning => (
        Icons.warning_amber_outlined,
        'Warning',
        sensoryFriendlyMode ? a11y.accentSoft : colors.errorContainer,
        sensoryFriendlyMode ? colors.onSurface : colors.onErrorContainer,
        sensoryFriendlyMode
            ? a11y.accent.withValues(alpha: 0.45)
            : colors.error.withValues(alpha: 0.35),
      ),
      EnvironmentalAlertSeverity.advisory => (
        Icons.info_outline,
        'Advisory',
        a11y.accentSoft,
        colors.onSurface,
        a11y.accent.withValues(alpha: 0.45),
      ),
      EnvironmentalAlertSeverity.info => (
        Icons.notifications_none_outlined,
        'Info',
        a11y.secondarySurface,
        colors.onSurface,
        a11y.subtleBorder,
      ),
    };

    return Semantics(
      liveRegion: alert.severity == EnvironmentalAlertSeverity.warning,
      label: '$severityLabel: ${alert.title}. ${alert.message}',
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(a11y.cardPadding),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(a11y.cardRadius),
          border: Border.all(
            color: a11y.highContrast ? colors.onSurface : border,
            width: a11y.borderWidth,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ExcludeSemantics(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: foreground.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: foreground),
              ),
            ),
            SizedBox(width: a11y.itemSpacing),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SamanvayaEyebrow(
                    severityLabel,
                    color: foreground,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$severityLabel · ${alert.title}',
                    style: textTheme.titleSmall?.copyWith(color: foreground),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alert.message,
                    style: textTheme.bodyMedium?.copyWith(color: foreground),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
