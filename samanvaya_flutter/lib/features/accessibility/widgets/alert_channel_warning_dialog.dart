// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';

/// Accessible confirmation dialog shown before disabling all three alert
/// channels (`audio`, `haptic`, and `visual`) simultaneously.
///
/// Supports both warn-with-override (`allowOverride: true`) and strict-block
/// (`allowOverride: false`) modes pending Member 1's final UX confirmation.
class AlertChannelWarningDialog extends StatelessWidget {
  const AlertChannelWarningDialog({
    super.key,
    this.allowOverride = true,
    this.onKeepAlertsOn,
    this.onConfirmDisableAll,
  });

  /// Whether the user may override the warning and turn off all channels.
  final bool allowOverride;

  /// Optional callback invoked when the user chooses to keep alerts enabled.
  final VoidCallback? onKeepAlertsOn;

  /// Optional callback invoked when the user confirms disabling all channels.
  final VoidCallback? onConfirmDisableAll;

  /// Opens the dialog and returns `true` only if the user confirms override.
  static Future<bool> show(
    BuildContext context, {
    bool allowOverride = true,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => AlertChannelWarningDialog(allowOverride: allowOverride),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);

    return AlertDialog(
      icon: ExcludeSemantics(
        child: Icon(
          Icons.warning_amber_outlined,
          color: colors.error,
          size: 32,
        ),
      ),
      title: const Text('All alert channels will be off'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Turning off audio, haptic, and visual alerts at the same time '
              'means environmental advisories and assistive notices will not '
              'actively notify you.',
              style: textTheme.bodyMedium,
            ),
            SizedBox(height: a11y.itemSpacing),
            Text(
              allowOverride
                  ? 'Keep at least one alert channel enabled unless you are sure.'
                  : 'At least one alert channel must remain enabled.',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      actionsOverflowButtonSpacing: 8,
      actions: <Widget>[
        if (allowOverride)
          TextButton(
            key: const Key('alert_warning_disable_button'),
            onPressed: () {
              onConfirmDisableAll?.call();
              Navigator.of(context).pop(true);
            },
            child: const Text('Turn off anyway'),
          ),
        FilledButton(
          key: const Key('alert_warning_keep_button'),
          onPressed: () {
            onKeepAlertsOn?.call();
            Navigator.of(context).pop(false);
          },
          child: const Text('Keep alerts on'),
        ),
      ],
    );
  }
}
