// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';

/// Reusable accessible toggle tile accepting plain primitives and callbacks.
///
/// Intentionally decoupled from Member 1's `PreferencesService`.
class PreferenceToggleTile extends StatelessWidget {
  const PreferenceToggleTile({
    super.key,
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
    this.icon,
  });

  /// Primary setting label.
  final String title;

  /// Plain-language description explaining the effect of the toggle.
  final String description;

  /// Current boolean value.
  final bool value;

  /// Callback invoked when the user toggles the switch (`null` disables it).
  final ValueChanged<bool>? onChanged;

  /// Optional leading icon for quick visual scanning.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final a11y = AccessibilityThemeExtension.of(context);

    return Card(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: a11y.minTouchTarget),
        child: SwitchListTile(
          value: value,
          onChanged: onChanged,
          secondary: icon == null
              ? null
              : ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: a11y.secondarySurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: a11y.highContrast
                            ? colors.onSurface
                            : a11y.subtleBorder,
                        width: a11y.borderWidth,
                      ),
                    ),
                    child: Icon(icon, size: 20, color: colors.onSurface),
                  ),
                ),
          title: Text(title, style: textTheme.titleMedium),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(description, style: textTheme.bodyMedium),
          ),
          contentPadding: EdgeInsets.symmetric(
            horizontal: a11y.cardPadding,
            vertical: a11y.simplifiedLayout ? 10 : 6,
          ),
        ),
      ),
    );
  }
}
