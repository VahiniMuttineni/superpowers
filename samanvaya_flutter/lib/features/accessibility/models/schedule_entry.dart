import 'package:flutter/foundation.dart';

/// Local-first visual schedule entry matching the documented Member 4 contract
/// in `docs/api_contracts.md` Section 7.8.
///
/// Visual schedules stay on-device in MVP (no Serverpod table).
@immutable
class ScheduleEntry {
  const ScheduleEntry({
    required this.id,
    required this.title,
    required this.timeLabel,
    required this.iconKey,
    this.notes,
    this.isCompleted = false,
    this.sortOrder = 0,
  });

  /// Maximum allowed character length for [title].
  static const int maxTitleLength = 80;

  /// Stable local identifier for the schedule item.
  final String id;

  /// Short non-empty heading shown on the schedule card (max 80 chars).
  final String title;

  /// Display time text (e.g., `'08:00 AM'`, `'Morning'`).
  final String timeLabel;

  /// Logical icon identifier mapped by the UI layer (e.g., `'alarm'`, `'walk'`).
  final String iconKey;

  /// Optional supporting note or reminder text.
  final String? notes;

  /// Whether the user has marked this entry completed.
  final bool isCompleted;

  /// Explicit ascending display order (`>= 0`).
  final int sortOrder;

  /// Validates this entry against contract rules and returns a plain-language
  /// error message, or `null` when valid.
  String? validate() {
    if (id.trim().isEmpty) {
      return 'Schedule entry ID cannot be empty.';
    }
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      return 'Schedule title cannot be empty.';
    }
    if (trimmedTitle.length > maxTitleLength) {
      return 'Schedule title must be $maxTitleLength characters or fewer.';
    }
    if (timeLabel.trim().isEmpty) {
      return 'Time label cannot be empty.';
    }
    if (iconKey.trim().isEmpty) {
      return 'Icon key cannot be empty.';
    }
    if (sortOrder < 0) {
      return 'Sort order must be zero or greater.';
    }
    return null;
  }

  /// Whether all field constraints pass.
  bool get isValid => validate() == null;

  /// Returns a normalized copy with trimmed string fields and blank notes
  /// converted to `null`.
  ScheduleEntry normalized() {
    final trimmedNotes = notes?.trim();
    return ScheduleEntry(
      id: id.trim(),
      title: title.trim(),
      timeLabel: timeLabel.trim(),
      iconKey: iconKey.trim(),
      notes: (trimmedNotes == null || trimmedNotes.isEmpty)
          ? null
          : trimmedNotes,
      isCompleted: isCompleted,
      sortOrder: sortOrder,
    );
  }

  /// Returns a new [ScheduleEntry] with updated fields.
  ScheduleEntry copyWith({
    String? id,
    String? title,
    String? timeLabel,
    String? iconKey,
    String? notes,
    bool clearNotes = false,
    bool? isCompleted,
    int? sortOrder,
  }) {
    return ScheduleEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      timeLabel: timeLabel ?? this.timeLabel,
      iconKey: iconKey ?? this.iconKey,
      notes: clearNotes ? null : (notes ?? this.notes),
      isCompleted: isCompleted ?? this.isCompleted,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ScheduleEntry &&
        other.id == id &&
        other.title == title &&
        other.timeLabel == timeLabel &&
        other.iconKey == iconKey &&
        other.notes == notes &&
        other.isCompleted == isCompleted &&
        other.sortOrder == sortOrder;
  }

  @override
  int get hashCode =>
      Object.hash(id, title, timeLabel, iconKey, notes, isCompleted, sortOrder);
}
