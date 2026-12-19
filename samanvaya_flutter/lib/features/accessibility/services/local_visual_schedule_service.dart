import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/services/local_key_value_store.dart';
import '../models/schedule_entry.dart';
import 'visual_schedule_service.dart';

/// Local-first [VisualScheduleService] backed by Member 1's
/// [LocalKeyValueStore] (`SharedPreferencesAsync` via
/// [SharedPreferencesKeyValueStore]).
///
/// Visual schedules stay strictly on-device in MVP (no Serverpod table).
/// - On first run (no stored key), seeds [defaultStarterEntries] and saves them.
/// - Once saved, an intentionally empty schedule (`[]`) stays empty.
/// - If stored JSON is malformed or corrupt, resets safely to
///   [defaultStarterEntries] (or empty when [resetToStarterOnCorrupt] is false)
///   and exposes a safe recovery path without crashing.
class LocalVisualScheduleService implements VisualScheduleService {
  LocalVisualScheduleService({
    LocalKeyValueStore? store,
    this.storageKey = defaultStorageKey,
    List<ScheduleEntry>? seedEntries,
    this.resetToStarterOnCorrupt = true,
  }) : _store = store ?? SharedPreferencesKeyValueStore(),
       _seedEntries = List<ScheduleEntry>.unmodifiable(
         seedEntries ?? defaultStarterEntries,
       );

  /// Versioned storage key for local visual schedules.
  static const String defaultStorageKey = 'samanvaya.visual_schedules.v1';

  /// Starter offline daily routine items seeded only on first run or recovery.
  static const List<ScheduleEntry> defaultStarterEntries = <ScheduleEntry>[
    ScheduleEntry(
      id: 'morning-check-in',
      title: 'Morning check-in and hydration',
      timeLabel: '08:00 AM',
      iconKey: 'wb_sunny',
      notes: 'Review today’s weather and drink a glass of water.',
      sortOrder: 0,
    ),
    ScheduleEntry(
      id: 'midday-break',
      title: 'Quiet sensory break',
      timeLabel: '12:30 PM',
      iconKey: 'self_improvement',
      notes: 'Take 10 minutes in a calm, low-noise space.',
      sortOrder: 1,
    ),
    ScheduleEntry(
      id: 'afternoon-errand',
      title: 'Afternoon walk or errands',
      timeLabel: '04:00 PM',
      iconKey: 'directions_walk',
      notes: 'Check accessibility preferences before heading out.',
      sortOrder: 2,
    ),
    ScheduleEntry(
      id: 'evening-wind-down',
      title: 'Evening routine',
      timeLabel: '08:30 PM',
      iconKey: 'bedtime',
      notes: 'Prepare items for tomorrow and charge your device.',
      isCompleted: true,
      sortOrder: 3,
    ),
  ];

  final LocalKeyValueStore _store;
  final String storageKey;
  final List<ScheduleEntry> _seedEntries;
  final bool resetToStarterOnCorrupt;

  final List<ScheduleEntry> _items = <ScheduleEntry>[];
  final ValueNotifier<List<ScheduleEntry>> _entries =
      ValueNotifier<List<ScheduleEntry>>(const <ScheduleEntry>[]);
  bool _loaded = false;
  bool _disposed = false;
  bool _recoveredFromCorruptData = false;

  /// True if the most recent [load] detected and recovered from corrupt JSON.
  bool get recoveredFromCorruptData => _recoveredFromCorruptData;

  @override
  ValueListenable<List<ScheduleEntry>> get entries => _entries;

  /// Releases the internal notifier.
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _entries.dispose();
  }

  @override
  Future<void> load() async {
    _recoveredFromCorruptData = false;
    final String? raw;
    try {
      raw = await _store.readString(storageKey);
    } on MissingPluginException {
      throw const VisualScheduleUnavailableException(
        'Local schedule storage is unavailable on this device.',
      );
    } on UnsupportedError {
      throw const VisualScheduleUnavailableException(
        'Local schedule storage is unavailable on this device.',
      );
    } on PlatformException {
      throw const VisualScheduleUnavailableException(
        'Local schedule storage could not be accessed right now.',
      );
    } catch (_) {
      throw const VisualScheduleException(
        'Unable to read your saved visual schedule. Please retry.',
      );
    }

    if (raw == null) {
      _items
        ..clear()
        ..addAll(_seedEntries);
      _sortItems();
      _loaded = true;
      await _persistBestEffort();
      _publish();
      return;
    }

    final parsed = _decodeEntries(raw);
    if (parsed == null) {
      _recoveredFromCorruptData = true;
      _items
        ..clear()
        ..addAll(resetToStarterOnCorrupt ? _seedEntries : const []);
      _sortItems();
      _loaded = true;
      await _persistBestEffort();
      _publish();
      return;
    }

    _items
      ..clear()
      ..addAll(parsed);
    _sortItems();
    _loaded = true;
    _publish();
  }

  @override
  Future<void> save(ScheduleEntry entry) async {
    if (!_loaded) {
      await load();
    }

    final normalized = entry.normalized();
    final validationError = normalized.validate();
    if (validationError != null) {
      throw VisualScheduleException(validationError);
    }

    final previous = List<ScheduleEntry>.of(_items);
    final index = _items.indexWhere((item) => item.id == normalized.id);
    if (index >= 0) {
      _items[index] = normalized;
    } else {
      _items.add(normalized);
    }
    _sortItems();

    try {
      await _persist();
    } catch (error) {
      _items
        ..clear()
        ..addAll(previous);
      rethrow;
    }
    _publish();
  }

  @override
  Future<void> toggleCompleted(String id) async {
    if (!_loaded) {
      await load();
    }

    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) {
      throw VisualScheduleException('Schedule entry "$id" was not found.');
    }

    final previous = List<ScheduleEntry>.of(_items);
    final current = _items[index];
    _items[index] = current.copyWith(isCompleted: !current.isCompleted);

    try {
      await _persist();
    } catch (error) {
      _items
        ..clear()
        ..addAll(previous);
      rethrow;
    }
    _publish();
  }

  @override
  Future<void> remove(String id) async {
    if (!_loaded) {
      await load();
    }

    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) {
      throw VisualScheduleException('Schedule entry "$id" was not found.');
    }

    final previous = List<ScheduleEntry>.of(_items);
    _items.removeAt(index);

    try {
      await _persist();
    } catch (error) {
      _items
        ..clear()
        ..addAll(previous);
      rethrow;
    }
    _publish();
  }

  Future<void> _persistBestEffort() async {
    try {
      await _persist();
    } on VisualScheduleException {
      // Keep in-memory seed/recovery usable even if initial save fails.
    }
  }

  Future<void> _persist() async {
    final encoded = jsonEncode(
      _items.map(_encodeEntry).toList(growable: false),
    );
    try {
      await _store.writeString(storageKey, encoded);
    } on MissingPluginException {
      throw const VisualScheduleUnavailableException(
        'Local schedule storage is unavailable on this device.',
      );
    } on UnsupportedError {
      throw const VisualScheduleUnavailableException(
        'Local schedule storage is unavailable on this device.',
      );
    } on PlatformException {
      throw const VisualScheduleUnavailableException(
        'Local schedule storage could not be saved right now.',
      );
    } catch (_) {
      throw const VisualScheduleException(
        'Unable to save your visual schedule changes. Please retry.',
      );
    }
  }

  static Map<String, dynamic> _encodeEntry(ScheduleEntry entry) {
    return <String, dynamic>{
      'id': entry.id,
      'title': entry.title,
      'timeLabel': entry.timeLabel,
      'iconKey': entry.iconKey,
      'notes': entry.notes,
      'isCompleted': entry.isCompleted,
      'sortOrder': entry.sortOrder,
    };
  }

  static List<ScheduleEntry>? _decodeEntries(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) {
        return null;
      }

      final result = <ScheduleEntry>[];
      final seenIds = <String>{};
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) {
          return null;
        }
        final id = item['id'];
        final title = item['title'];
        final timeLabel = item['timeLabel'];
        final iconKey = item['iconKey'];
        final notes = item['notes'];
        final isCompleted = item['isCompleted'];
        final sortOrder = item['sortOrder'];

        if (id is! String ||
            title is! String ||
            timeLabel is! String ||
            iconKey is! String ||
            (notes != null && notes is! String) ||
            (isCompleted != null && isCompleted is! bool) ||
            (sortOrder != null && sortOrder is! int)) {
          return null;
        }

        final entry = ScheduleEntry(
          id: id,
          title: title,
          timeLabel: timeLabel,
          iconKey: iconKey,
          notes: notes,
          isCompleted: isCompleted ?? false,
          sortOrder: sortOrder ?? result.length,
        ).normalized();

        if (!entry.isValid || !seenIds.add(entry.id)) {
          return null;
        }
        result.add(entry);
      }
      return result;
    } catch (_) {
      return null;
    }
  }

  void _sortItems() {
    _items.sort((a, b) {
      final orderCompare = a.sortOrder.compareTo(b.sortOrder);
      if (orderCompare != 0) {
        return orderCompare;
      }
      return a.id.compareTo(b.id);
    });
  }

  void _publish() {
    if (!_disposed) {
      _entries.value = List<ScheduleEntry>.unmodifiable(_items);
    }
  }
}
