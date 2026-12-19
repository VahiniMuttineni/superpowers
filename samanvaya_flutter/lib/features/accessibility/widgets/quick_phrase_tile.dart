// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';

/// Callback-based AAC quick phrase card (no TTS or `QuickPhraseService`).
///
/// Accepts plain primitive values so the widget stays reusable before Member 1
/// confirms the shared `QuickPhraseService` and TTS contracts.
class QuickPhraseTile extends StatelessWidget {
  const QuickPhraseTile({
    super.key,
    required this.label,
    required this.phraseText,
    this.category = 'general',
    this.isFavorite = false,
    this.isSelected = false,
    required this.onTap,
    this.onToggleFavorite,
    this.onEdit,
    this.onDelete,
  });

  final String label;
  final String phraseText;
  final String category;
  final bool isFavorite;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onToggleFavorite;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);
    final minTarget = a11y.minTouchTarget;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '$label${isFavorite ? ', favorite' : ''}. $phraseText. '
          'Category $category.',
      child: Card(
        color: isSelected ? a11y.accentSoft : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(a11y.cardRadius),
          side: BorderSide(
            color: isSelected
                ? (a11y.highContrast ? colors.onSurface : a11y.accent)
                : (a11y.highContrast ? colors.onSurface : a11y.subtleBorder),
            width: isSelected ? 2.0 : a11y.borderWidth,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(a11y.cardRadius),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(a11y.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            label,
                            style: textTheme.titleMedium?.copyWith(
                              color: colors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            phraseText,
                            style: textTheme.bodyMedium?.copyWith(
                              color: isSelected
                                  ? colors.onSurface
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isFavorite && onToggleFavorite == null)
                      ExcludeSemantics(
                        child: Icon(
                          Icons.star,
                          color: a11y.highContrast
                              ? colors.onSurface
                              : a11y.accent,
                        ),
                      ),
                  ],
                ),
                SizedBox(height: a11y.itemSpacing),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (!a11y.simplifiedLayout)
                      Chip(
                        label: Text(category),
                        backgroundColor: a11y.secondarySurface,
                        visualDensity: VisualDensity.compact,
                      ),
                    if (onToggleFavorite != null)
                      IconButton(
                        constraints: BoxConstraints(
                          minWidth: minTarget,
                          minHeight: minTarget,
                        ),
                        tooltip: isFavorite
                            ? 'Remove from favorites'
                            : 'Add to favorites',
                        onPressed: onToggleFavorite,
                        icon: Icon(
                          isFavorite ? Icons.star : Icons.star_border,
                          color: isFavorite
                              ? (a11y.highContrast
                                    ? colors.onSurface
                                    : a11y.accent)
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    if (onEdit != null)
                      IconButton(
                        constraints: BoxConstraints(
                          minWidth: minTarget,
                          minHeight: minTarget,
                        ),
                        tooltip: 'Edit phrase',
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    if (onDelete != null)
                      IconButton(
                        constraints: BoxConstraints(
                          minWidth: minTarget,
                          minHeight: minTarget,
                        ),
                        tooltip: 'Delete phrase',
                        onPressed: onDelete,
                        icon: Icon(Icons.delete_outline, color: colors.error),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
