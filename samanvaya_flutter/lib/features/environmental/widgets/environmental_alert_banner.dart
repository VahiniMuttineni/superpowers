// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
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
    ) = switch (alert.severity) {
      EnvironmentalAlertSeverity.warning => (
        Icons.warning_amber_outlined,
        'Warning',
        sensoryFriendlyMode ? colors.secondaryContainer : colors.errorContainer,
        sensoryFriendlyMode
            ? colors.onSecondaryContainer
            : colors.onErrorContainer,
      ),
      EnvironmentalAlertSeverity.advisory => (
        Icons.info_outline,
        'Advisory',
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      EnvironmentalAlertSeverity.info => (
        Icons.notifications_none_outlined,
        'Info',
        colors.surfaceContainerHighest,
        colors.onSurface,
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
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: a11y.highContrast
                ? colors.onSurface
                : foreground.withValues(alpha: 0.4),
            width: a11y.borderWidth,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ExcludeSemantics(child: Icon(icon, size: 24, color: foreground)),
            SizedBox(width: a11y.itemSpacing),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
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
