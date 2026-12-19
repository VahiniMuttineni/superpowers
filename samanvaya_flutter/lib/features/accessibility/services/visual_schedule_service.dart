import 'package:flutter/foundation.dart';

import '../models/schedule_entry.dart';

/// Local-first Dart interface for visual schedules matching
/// `docs/api_contracts.md` Section 7.8 (no Serverpod table in MVP).
abstract interface class VisualScheduleService {
  ValueListenable<List<ScheduleEntry>> get entries;
  Future<void> load();
  Future<void> save(ScheduleEntry entry);
  Future<void> toggleCompleted(String id);
  Future<void> remove(String id);
}

/// Recoverable failure raised by a [VisualScheduleService] implementation.
class VisualScheduleException implements Exception {
  const VisualScheduleException(this.message);

  final String message;

  @override
  String toString() => 'VisualScheduleException: $message';
}

/// Thrown when local visual schedule storage is unavailable on this platform.
class VisualScheduleUnavailableException extends VisualScheduleException {
  const VisualScheduleUnavailableException(super.message);

  @override
  String toString() => 'VisualScheduleUnavailableException: $message';
}

/// Deterministic mock scenarios for local development, demos, and tests.
enum MockVisualScheduleScenario { populated, empty, error, unavailable }

/// In-memory mock implementation of [VisualScheduleService].
///
/// Requires zero packages, permissions, or backend dependencies.
class MockVisualScheduleService implements VisualScheduleService {
  MockVisualScheduleService({
    this.scenario = MockVisualScheduleScenario.populated,
    this.delay = Duration.zero,
    List<ScheduleEntry>? initialEntries,
  }) : _seedEntries = List<ScheduleEntry>.unmodifiable(
         initialEntries ?? _defaultEntries,
       );

  /// Active deterministic load scenario.
  MockVisualScheduleScenario scenario;

  /// Optional artificial latency for testing loading and async safety.
  Duration delay;

  final List<ScheduleEntry> _seedEntries;
  final List<ScheduleEntry> _items = <ScheduleEntry>[];
  final ValueNotifier<List<ScheduleEntry>> _entries =
      ValueNotifier<List<ScheduleEntry>>(const <ScheduleEntry>[]);

  static final List<ScheduleEntry> _defaultEntries = <ScheduleEntry>[
    const ScheduleEntry(
      id: 'morning-check-in',
      title: 'Morning check-in and hydration',
      timeLabel: '08:00 AM',
      iconKey: 'wb_sunny',
      notes: 'Review today’s weather and drink a glass of water.',
      sortOrder: 0,
    ),
    const ScheduleEntry(
      id: 'midday-break',
      title: 'Quiet sensory break',
      timeLabel: '12:30 PM',
      iconKey: 'self_improvement',
      notes: 'Take 10 minutes in a calm, low-noise space.',
      sortOrder: 1,
    ),
    const ScheduleEntry(
      id: 'afternoon-errand',
      title: 'Afternoon walk or errands',
      timeLabel: '04:00 PM',
      iconKey: 'directions_walk',
      notes: 'Check accessibility preferences before heading out.',
      sortOrder: 2,
    ),
    const ScheduleEntry(
      id: 'evening-wind-down',
      title: 'Evening routine',
      timeLabel: '08:30 PM',
      iconKey: 'bedtime',
      notes: 'Prepare items for tomorrow and charge your device.',
      isCompleted: true,
      sortOrder: 3,
    ),
  ];

  @override
  ValueListenable<List<ScheduleEntry>> get entries => _entries;

  /// Releases the underlying [ValueNotifier].
  void dispose() {
    _entries.dispose();
  }

  @override
  Future<void> load() async {
    await _maybeDelay();

    switch (scenario) {
      case MockVisualScheduleScenario.error:
        throw const VisualScheduleException(
          'Unable to load your visual schedule right now. Please retry.',
        );
      case MockVisualScheduleScenario.unavailable:
        throw const VisualScheduleUnavailableException(
          'Local schedule storage is unavailable on this device.',
        );
      case MockVisualScheduleScenario.empty:
        _items.clear();
        _publish();
        return;
      case MockVisualScheduleScenario.populated:
        if (_items.isEmpty) {
          _items.addAll(_seedEntries);
          _sortItems();
        }
        _publish();
        return;
    }
  }

  @override
  Future<void> save(ScheduleEntry entry) async {
    await _maybeDelay();
    _ensureWritable();

    final normalized = entry.normalized();
    final validationError = normalized.validate();
    if (validationError != null) {
      throw VisualScheduleException(validationError);
    }

    final existingIndex = _items.indexWhere((item) => item.id == normalized.id);
    if (existingIndex >= 0) {
      _items[existingIndex] = normalized;
    } else {
      _items.add(normalized);
    }

    _sortItems();
    _publish();
  }

  @override
  Future<void> toggleCompleted(String id) async {
    await _maybeDelay();
    _ensureWritable();

    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) {
      throw VisualScheduleException('Schedule entry "$id" was not found.');
    }

    final current = _items[index];
    _items[index] = current.copyWith(isCompleted: !current.isCompleted);
    _publish();
  }

  @override
  Future<void> remove(String id) async {
    await _maybeDelay();
    _ensureWritable();

    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) {
      throw VisualScheduleException('Schedule entry "$id" was not found.');
    }

    _items.removeAt(index);
    _publish();
  }

  void _ensureWritable() {
    if (scenario == MockVisualScheduleScenario.unavailable) {
      throw const VisualScheduleUnavailableException(
        'Local schedule storage is unavailable on this device.',
      );
    }
    if (scenario == MockVisualScheduleScenario.error) {
      throw const VisualScheduleException(
        'Unable to update your visual schedule right now. Please retry.',
      );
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
    _entries.value = List<ScheduleEntry>.unmodifiable(_items);
  }

  Future<void> _maybeDelay() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
  }
}
