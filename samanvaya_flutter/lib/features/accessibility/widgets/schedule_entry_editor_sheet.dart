// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../models/schedule_entry.dart';
import 'schedule_entry_card.dart';

/// Available icon choices for visual schedule items.
const List<(String key, String label)> kScheduleIconOptions =
    <(String, String)>[
      ('wb_sunny', 'Morning'),
      ('self_improvement', 'Break'),
      ('directions_walk', 'Walk'),
      ('bedtime', 'Evening'),
      ('menu_book', 'Study'),
      ('local_drink', 'Water'),
      ('restaurant', 'Meal'),
      ('event', 'General'),
    ];

/// Modal bottom sheet form for adding or editing a [ScheduleEntry].
///
/// Validates contract rules (`title` non-empty and max 80 chars, required
/// `timeLabel` and `iconKey`) and returns the edited entry via [onSave] or
/// `Navigator.pop`.
class ScheduleEntryEditorSheet extends StatefulWidget {
  const ScheduleEntryEditorSheet({
    super.key,
    this.initialEntry,
    this.nextSortOrder = 0,
    this.onSave,
    this.idGenerator,
  });

  /// Existing entry to edit, or `null` when creating a new entry.
  final ScheduleEntry? initialEntry;

  /// Default sort order assigned when adding a new entry.
  final int nextSortOrder;

  /// Optional callback invoked with the validated entry on submit.
  final ValueChanged<ScheduleEntry>? onSave;

  /// Optional ID generator for newly created entries.
  final String Function()? idGenerator;

  /// Opens the editor inside a scrollable modal bottom sheet.
  static Future<ScheduleEntry?> show(
    BuildContext context, {
    ScheduleEntry? initialEntry,
    int nextSortOrder = 0,
  }) {
    return showModalBottomSheet<ScheduleEntry>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ScheduleEntryEditorSheet(
        initialEntry: initialEntry,
        nextSortOrder: nextSortOrder,
      ),
    );
  }

  @override
  State<ScheduleEntryEditorSheet> createState() =>
      _ScheduleEntryEditorSheetState();
}

class _ScheduleEntryEditorSheetState extends State<ScheduleEntryEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _timeController;
  late final TextEditingController _notesController;
  late String _iconKey;

  bool get _isEditing => widget.initialEntry != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialEntry;
    _titleController = TextEditingController(text: initial?.title ?? '');
    _timeController = TextEditingController(text: initial?.timeLabel ?? '');
    _notesController = TextEditingController(text: initial?.notes ?? '');
    _iconKey = initial?.iconKey ?? kScheduleIconOptions.first.$1;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _timeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final existing = widget.initialEntry;
    final id =
        existing?.id ??
        widget.idGenerator?.call() ??
        'schedule-${DateTime.now().microsecondsSinceEpoch}';

    final candidate = ScheduleEntry(
      id: id,
      title: _titleController.text,
      timeLabel: _timeController.text,
      iconKey: _iconKey,
      notes: _notesController.text,
      isCompleted: existing?.isCompleted ?? false,
      sortOrder: existing?.sortOrder ?? widget.nextSortOrder,
    ).normalized();

    if (candidate.validate() != null) {
      return;
    }

    if (widget.onSave != null) {
      widget.onSave!(candidate);
    }
    Navigator.of(context).pop(candidate);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        a11y.pagePadding,
        a11y.pagePadding,
        a11y.pagePadding,
        a11y.pagePadding + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                _isEditing ? 'Edit schedule item' : 'Add schedule item',
                style: textTheme.titleLarge,
              ),
              SizedBox(height: a11y.sectionSpacing),
              TextFormField(
                key: const Key('schedule_title_field'),
                controller: _titleController,
                maxLength: ScheduleEntry.maxTitleLength,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g., Morning check-in',
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Schedule title cannot be empty.';
                  }
                  if (trimmed.length > ScheduleEntry.maxTitleLength) {
                    return 'Schedule title must be ${ScheduleEntry.maxTitleLength} characters or fewer.';
                  }
                  return null;
                },
              ),
              SizedBox(height: a11y.itemSpacing),
              TextFormField(
                key: const Key('schedule_time_field'),
                controller: _timeController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Time label',
                  hintText: 'e.g., 08:00 AM or Morning',
                ),
                validator: (value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'Time label cannot be empty.';
                  }
                  return null;
                },
              ),
              SizedBox(height: a11y.itemSpacing),
              Text('Icon', style: textTheme.titleSmall),
              SizedBox(height: a11y.itemSpacing / 2),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kScheduleIconOptions
                    .map(
                      (option) => ChoiceChip(
                        avatar: ExcludeSemantics(
                          child: Icon(scheduleIconForKey(option.$1), size: 18),
                        ),
                        label: Text(option.$2),
                        selected: _iconKey == option.$1,
                        onSelected: (_) {
                          setState(() {
                            _iconKey = option.$1;
                          });
                        },
                      ),
                    )
                    .toList(growable: false),
              ),
              SizedBox(height: a11y.itemSpacing),
              TextFormField(
                key: const Key('schedule_notes_field'),
                controller: _notesController,
                minLines: 2,
                maxLines: 4,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Add a short reminder or context',
                ),
              ),
              SizedBox(height: a11y.sectionSpacing),
              Wrap(
                spacing: a11y.itemSpacing,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: <Widget>[
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    key: const Key('schedule_save_button'),
                    onPressed: _submit,
                    child: Text(_isEditing ? 'Save changes' : 'Add item'),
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
