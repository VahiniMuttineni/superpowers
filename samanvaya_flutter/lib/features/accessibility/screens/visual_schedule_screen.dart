// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/accessibility_feature_state.dart';
import '../models/schedule_entry.dart';
import '../providers/visual_schedule_controller.dart';
import '../services/local_visual_schedule_service.dart';
import '../services/visual_schedule_service.dart';
import '../widgets/schedule_entry_card.dart';
import '../widgets/schedule_entry_editor_sheet.dart';

/// Local-first visual schedule screen (`/accessibility/schedules`).
///
/// Uses [VisualScheduleController] and handles `loading`, `success`, `empty`,
/// `error`, and `unavailable` states with accessible retry and CRUD actions.
class VisualScheduleScreen extends StatefulWidget {
  const VisualScheduleScreen({
    super.key,
    this.controller,
    this.useLocalPersistence = true,
  });

  /// Optional externally owned controller (primarily for tests or parent DI).
  final VisualScheduleController? controller;

  /// When `true` and [controller] is omitted, persists schedules locally via
  /// [LocalVisualScheduleService] (`SharedPreferencesAsync`).
  final bool useLocalPersistence;

  @override
  State<VisualScheduleScreen> createState() => _VisualScheduleScreenState();
}

class _VisualScheduleScreenState extends State<VisualScheduleScreen> {
  VisualScheduleService? _ownedService;
  VisualScheduleController? _ownedController;

  VisualScheduleController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      final service = widget.useLocalPersistence
          ? LocalVisualScheduleService()
          : MockVisualScheduleService();
      _ownedService = service;
      _ownedController = VisualScheduleController(service: service);
    }
    _controller.load();
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    final owned = _ownedService;
    if (owned is LocalVisualScheduleService) {
      owned.dispose();
    } else if (owned is MockVisualScheduleService) {
      owned.dispose();
    }
    super.dispose();
  }

  Future<void> _openAddSheet() async {
    final nextSortOrder = _controller.entries.isEmpty
        ? 0
        : _controller.entries
                  .map((entry) => entry.sortOrder)
                  .reduce((a, b) => a > b ? a : b) +
              1;

    final created = await ScheduleEntryEditorSheet.show(
      context,
      nextSortOrder: nextSortOrder,
    );
    if (created == null || !mounted) {
      return;
    }

    final ok = await _controller.addEntry(created);
    if (!mounted) {
      return;
    }
    _showMessage(
      ok
          ? 'Added "${created.title}".'
          : (_controller.state.errorMessage ?? 'Could not add item.'),
    );
  }

  Future<void> _openEditSheet(ScheduleEntry entry) async {
    final updated = await ScheduleEntryEditorSheet.show(
      context,
      initialEntry: entry,
    );
    if (updated == null || !mounted) {
      return;
    }

    final ok = await _controller.updateEntry(updated);
    if (!mounted) {
      return;
    }
    _showMessage(
      ok
          ? 'Updated "${updated.title}".'
          : (_controller.state.errorMessage ?? 'Could not update item.'),
    );
  }

  Future<void> _confirmDelete(ScheduleEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete schedule item?'),
        content: Text('Remove "${entry.title}" from your visual schedule?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_delete_schedule_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final ok = await _controller.deleteEntry(entry.id);
    if (!mounted) {
      return;
    }
    _showMessage(
      ok
          ? 'Deleted "${entry.title}".'
          : (_controller.state.errorMessage ?? 'Could not delete item.'),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Visual Schedule'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh schedule',
            onPressed: _controller.retry,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final state = _controller.state;
          if (!state.isSuccess) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton.extended(
            key: const Key('add_schedule_fab'),
            onPressed: state.isSubmitting ? null : _openAddSheet,
            icon: const Icon(Icons.add),
            label: const Text('Add item'),
          );
        },
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final state = _controller.state;

            return LayoutBuilder(
              builder: (context, constraints) {
                final maxWidth = constraints.maxWidth >= 760 ? 760.0 : 560.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    a11y.pagePadding,
                    a11y.pagePadding,
                    a11y.pagePadding,
                    a11y.pagePadding + 88,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: _buildBody(
                        state: state,
                        a11y: a11y,
                        colors: colors,
                        textTheme: textTheme,
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody({
    required AccessibilityFeatureState<List<ScheduleEntry>> state,
    required AccessibilityThemeExtension a11y,
    required ColorScheme colors,
    required TextTheme textTheme,
  }) {
    switch (state.status) {
      case AccessibilityFeatureStatus.loading:
        return Card(
          child: Padding(
            padding: EdgeInsets.all(a11y.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Loading visual schedule…', style: textTheme.titleMedium),
                SizedBox(height: a11y.itemSpacing),
                if (!a11y.reduceMotion) ...<Widget>[
                  const LinearProgressIndicator(),
                  SizedBox(height: a11y.itemSpacing),
                ],
                Text(
                  'Preparing your local daily routine items.',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        );

      case AccessibilityFeatureStatus.unavailable:
        return _MessageStateCard(
          icon: Icons.info_outline,
          title: 'Visual schedule unavailable',
          message:
              state.unavailableMessage ??
              'Local schedule storage is unavailable on this device.',
          accentColor: colors.onSurfaceVariant,
          onRetry: _controller.retry,
        );

      case AccessibilityFeatureStatus.error:
        final cached = state.data ?? const <ScheduleEntry>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _MessageStateCard(
              icon: Icons.error_outline,
              title: 'Could not load visual schedule',
              message:
                  state.errorMessage ??
                  'Something went wrong while reading your schedule.',
              accentColor: colors.error,
              onRetry: _controller.retry,
            ),
            if (cached.isNotEmpty) ...<Widget>[
              SizedBox(height: a11y.sectionSpacing),
              Text('Previously loaded items', style: textTheme.titleSmall),
              SizedBox(height: a11y.itemSpacing),
              _buildEntryList(entries: cached, a11y: a11y),
            ],
          ],
        );

      case AccessibilityFeatureStatus.success:
        final entries = state.data ?? const <ScheduleEntry>[];
        if (entries.isEmpty) {
          return Card(
            child: Padding(
              padding: EdgeInsets.all(a11y.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      ExcludeSemantics(
                        child: Icon(
                          Icons.event_note_outlined,
                          size: 28,
                          color: colors.primary,
                        ),
                      ),
                      SizedBox(width: a11y.itemSpacing),
                      Expanded(
                        child: Text(
                          'No schedule items yet',
                          style: textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: a11y.itemSpacing),
                  Text(
                    'Add simple daily steps to keep your routine easy to follow offline.',
                    style: textTheme.bodyMedium,
                  ),
                  SizedBox(height: a11y.sectionSpacing),
                  FilledButton.icon(
                    onPressed: _openAddSheet,
                    icon: const Icon(Icons.add),
                    label: const Text('Add first item'),
                  ),
                ],
              ),
            ),
          );
        }

        final completedCount = entries.where((e) => e.isCompleted).length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SamanvayaHeroPanel(
              eyebrow: 'DAILY ROUTINE',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    '$completedCount of ${entries.length} completed',
                    style: textTheme.headlineSmall?.copyWith(
                      color: a11y.onHeroSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Local-first routine · stays on your device.',
                    style: textTheme.bodySmall?.copyWith(
                      color: a11y.onHeroMuted,
                    ),
                  ),
                  if (!a11y.reduceMotion && entries.isNotEmpty) ...<Widget>[
                    SizedBox(height: a11y.itemSpacing),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: completedCount / entries.length,
                        minHeight: 6,
                        backgroundColor: a11y.onHeroSurface.withValues(
                          alpha: 0.16,
                        ),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          a11y.highContrast
                              ? a11y.onHeroSurface
                              : (completedCount == entries.length
                                    ? a11y.success
                                    : a11y.accent),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: a11y.sectionSpacing),
            const SamanvayaSectionHeader(
              eyebrow: 'TIMELINE',
              title: 'Today’s steps',
            ),
            SizedBox(height: a11y.itemSpacing),
            _buildEntryList(entries: entries, a11y: a11y),
          ],
        );
    }
  }

  Widget _buildEntryList({
    required List<ScheduleEntry> entries,
    required AccessibilityThemeExtension a11y,
  }) {
    final colors = Theme.of(context).colorScheme;
    final railColor = a11y.highContrast ? colors.onSurface : a11y.subtleBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (var i = 0; i < entries.length; i++)
          if (a11y.simplifiedLayout) ...<Widget>[
            ScheduleEntryCard(
              key: ValueKey<String>(entries[i].id),
              entry: entries[i],
              onToggleCompleted: () =>
                  _controller.toggleCompleted(entries[i].id),
              onEdit: () => _openEditSheet(entries[i]),
              onDelete: () => _confirmDelete(entries[i]),
            ),
            if (i < entries.length - 1) SizedBox(height: a11y.itemSpacing),
          ] else
            Stack(
              children: <Widget>[
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 20,
                  child: ExcludeSemantics(
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: <Widget>[
                        Positioned(
                          top: i == 0 ? 28 : 0,
                          bottom: i == entries.length - 1 ? 28 : 0,
                          child: Container(
                            width: a11y.highContrast ? 2 : 1.5,
                            color: railColor,
                          ),
                        ),
                        Positioned(
                          top: 22,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: a11y.highContrast
                                  ? colors.onSurface
                                  : (entries[i].isCompleted
                                        ? a11y.success
                                        : a11y.accent),
                              border: Border.all(
                                color: colors.surface,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    left: 26,
                    bottom: i < entries.length - 1 ? a11y.itemSpacing : 0,
                  ),
                  child: ScheduleEntryCard(
                    key: ValueKey<String>(entries[i].id),
                    entry: entries[i],
                    onToggleCompleted: () =>
                        _controller.toggleCompleted(entries[i].id),
                    onEdit: () => _openEditSheet(entries[i]),
                    onDelete: () => _confirmDelete(entries[i]),
                  ),
                ),
              ],
            ),
      ],
    );
  }
}

class _MessageStateCard extends StatelessWidget {
  const _MessageStateCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.accentColor,
    required this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color accentColor;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(a11y.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: Icon(icon, size: 28, color: accentColor),
                ),
                SizedBox(width: a11y.itemSpacing),
                Expanded(child: Text(title, style: textTheme.titleMedium)),
              ],
            ),
            SizedBox(height: a11y.itemSpacing),
            Text(message, style: textTheme.bodyMedium),
            SizedBox(height: a11y.sectionSpacing),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
