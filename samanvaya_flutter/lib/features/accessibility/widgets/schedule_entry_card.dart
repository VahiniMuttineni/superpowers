// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/schedule_entry.dart';

/// Maps a logical [iconKey] from [ScheduleEntry] to a Material [IconData].
IconData scheduleIconForKey(String iconKey) {
  return switch (iconKey.trim().toLowerCase()) {
    'wb_sunny' || 'morning' => Icons.wb_sunny_outlined,
    'self_improvement' || 'break' => Icons.self_improvement_outlined,
    'directions_walk' || 'walk' => Icons.directions_walk_outlined,
    'bedtime' || 'evening' => Icons.bedtime_outlined,
    'menu_book' || 'study' => Icons.menu_book_outlined,
    'local_drink' || 'water' => Icons.local_drink_outlined,
    'restaurant' || 'meal' => Icons.restaurant_outlined,
    'alarm' => Icons.alarm_outlined,
    _ => Icons.event_outlined,
  };
}

/// Accessible card displaying a single local-first [ScheduleEntry].
///
/// Uses icons plus text labels (never color alone) to indicate completion and
/// enforces minimum tap target sizes from [AccessibilityThemeExtension].
class ScheduleEntryCard extends StatelessWidget {
  const ScheduleEntryCard({
    super.key,
    required this.entry,
    required this.onToggleCompleted,
    required this.onEdit,
    required this.onDelete,
  });

  final ScheduleEntry entry;
  final VoidCallback onToggleCompleted;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);
    final statusLabel = entry.isCompleted ? 'Completed' : 'Planned';
    final minTarget = a11y.minTouchTarget;

    return Semantics(
      container: true,
      label:
          '${entry.title}, ${entry.timeLabel}, $statusLabel'
          '${entry.notes != null ? '. ${entry.notes}' : ''}',
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(a11y.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ExcludeSemantics(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: entry.isCompleted
                            ? a11y.successSoft
                            : a11y.secondarySurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: a11y.highContrast
                              ? colors.onSurface
                              : (entry.isCompleted
                                    ? a11y.success.withValues(alpha: 0.35)
                                    : a11y.subtleBorder),
                          width: a11y.borderWidth,
                        ),
                      ),
                      child: Icon(
                        scheduleIconForKey(entry.iconKey),
                        size: 20,
                        color: entry.isCompleted
                            ? a11y.success
                            : colors.onSurface,
                      ),
                    ),
                  ),
                  SizedBox(width: a11y.itemSpacing),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          entry.title,
                          style: textTheme.titleMedium?.copyWith(
                            decoration: entry.isCompleted
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              entry.timeLabel,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            SamanvayaStatusPill(
                              label: statusLabel,
                              icon: entry.isCompleted
                                  ? Icons.check_circle
                                  : Icons.schedule,
                              backgroundColor: entry.isCompleted
                                  ? a11y.successSoft
                                  : a11y.secondarySurface,
                              foregroundColor: entry.isCompleted
                                  ? a11y.success
                                  : colors.onSurfaceVariant,
                              borderColor: a11y.highContrast
                                  ? colors.onSurface
                                  : (entry.isCompleted
                                        ? a11y.success.withValues(alpha: 0.35)
                                        : a11y.subtleBorder),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (entry.notes != null && entry.notes!.isNotEmpty) ...<Widget>[
                SizedBox(height: a11y.itemSpacing),
                Text(entry.notes!, style: textTheme.bodyMedium),
              ],
              SizedBox(height: a11y.itemSpacing),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  Semantics(
                    button: true,
                    label: entry.isCompleted
                        ? 'Mark ${entry.title} as not completed'
                        : 'Mark ${entry.title} as completed',
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: Size(minTarget, minTarget),
                      ),
                      onPressed: onToggleCompleted,
                      icon: Icon(
                        entry.isCompleted
                            ? Icons.undo_outlined
                            : Icons.check_circle_outline,
                      ),
                      label: Text(entry.isCompleted ? 'Undo' : 'Complete'),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Edit ${entry.title}',
                    child: IconButton(
                      constraints: BoxConstraints(
                        minWidth: minTarget,
                        minHeight: minTarget,
                      ),
                      tooltip: 'Edit',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Delete ${entry.title}',
                    child: IconButton(
                      constraints: BoxConstraints(
                        minWidth: minTarget,
                        minHeight: minTarget,
                      ),
                      tooltip: 'Delete',
                      onPressed: onDelete,
                      icon: Icon(Icons.delete_outline, color: colors.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
