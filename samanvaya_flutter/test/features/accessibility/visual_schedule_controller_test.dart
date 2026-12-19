import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/accessibility/models/accessibility_feature_state.dart';
import 'package:samanvaya/features/accessibility/models/schedule_entry.dart';
import 'package:samanvaya/features/accessibility/providers/visual_schedule_controller.dart';
import 'package:samanvaya/features/accessibility/services/visual_schedule_service.dart';

class _ControlledScheduleService implements VisualScheduleService {
  final ValueNotifier<List<ScheduleEntry>> _entries =
      ValueNotifier<List<ScheduleEntry>>(const <ScheduleEntry>[]);
  final List<Completer<void>> pendingLoads = <Completer<void>>[];

  @override
  ValueListenable<List<ScheduleEntry>> get entries => _entries;

  void setItems(List<ScheduleEntry> items) {
    _entries.value = List<ScheduleEntry>.unmodifiable(items);
  }

  @override
  Future<void> load() {
    final completer = Completer<void>();
    pendingLoads.add(completer);
    return completer.future;
  }

  @override
  Future<void> save(ScheduleEntry entry) async {}

  @override
  Future<void> toggleCompleted(String id) async {}

  @override
  Future<void> remove(String id) async {}

  void dispose() {
    _entries.dispose();
  }
}

void main() {
  group('VisualScheduleController', () {
    test('starts in loading state and loads populated schedule', () async {
      final service = MockVisualScheduleService();
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      expect(controller.state.isLoading, isTrue);
      expect(controller.entries, isEmpty);

      await controller.load();
      expect(controller.state.isSuccess, isTrue);
      expect(controller.entries.length, 4);
    });

    test('loads empty schedule as success with empty list', () async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.empty,
      );
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      await controller.load();
      expect(controller.state.isSuccess, isTrue);
      expect(controller.entries, isEmpty);
    });

    test('handles error state and recovers on retry', () async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.error,
      );
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      await controller.load();
      expect(controller.state.isError, isTrue);
      expect(controller.state.errorMessage, isNotNull);

      service.scenario = MockVisualScheduleScenario.populated;
      await controller.retry();
      expect(controller.state.isSuccess, isTrue);
      expect(controller.entries.length, 4);
    });

    test('handles unavailable service state cleanly', () async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.unavailable,
      );
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      await controller.load();
      expect(controller.state.isUnavailable, isTrue);
      expect(controller.state.unavailableMessage, isNotNull);
    });

    test('adds, edits, toggles, and deletes entries', () async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.empty,
      );
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      await controller.load();

      const entry = ScheduleEntry(
        id: 'study',
        title: 'Afternoon reading',
        timeLabel: '03:00 PM',
        iconKey: 'menu_book',
        sortOrder: 0,
      );

      expect(await controller.addEntry(entry), isTrue);
      expect(controller.entries.length, 1);

      final updated = entry.copyWith(title: 'Afternoon study session');
      expect(await controller.updateEntry(updated), isTrue);
      expect(controller.entries.single.title, 'Afternoon study session');

      expect(await controller.toggleCompleted('study'), isTrue);
      expect(controller.entries.single.isCompleted, isTrue);

      expect(await controller.toggleCompleted('study'), isTrue);
      expect(controller.entries.single.isCompleted, isFalse);

      expect(await controller.deleteEntry('study'), isTrue);
      expect(controller.entries, isEmpty);
    });

    test('rejects invalid add, missing update/toggle/delete cleanly', () async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.empty,
      );
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      await controller.load();

      final badAdd = await controller.addEntry(
        const ScheduleEntry(
          id: 'bad',
          title: '   ',
          timeLabel: '08:00 AM',
          iconKey: 'alarm',
        ),
      );
      expect(badAdd, isFalse);
      expect(controller.state.isError, isTrue);

      final missingUpdate = await controller.updateEntry(
        const ScheduleEntry(
          id: 'does-not-exist',
          title: 'Valid title',
          timeLabel: '09:00 AM',
          iconKey: 'alarm',
        ),
      );
      expect(missingUpdate, isFalse);
      expect(controller.state.errorMessage, contains('not found'));

      expect(await controller.toggleCompleted(''), isFalse);
      expect(await controller.deleteEntry(''), isFalse);
      expect(await controller.deleteEntry('missing'), isFalse);
    });

    test('guards against stale async loads and post-dispose updates', () async {
      final service = _ControlledScheduleService();
      final controller = VisualScheduleController(service: service);
      addTearDown(service.dispose);

      var notifications = 0;
      controller.addListener(() => notifications++);

      // Start two overlapping loads; first completes after second.
      final firstLoad = controller.load();
      final secondLoad = controller.load();

      service.setItems(const <ScheduleEntry>[
        ScheduleEntry(
          id: 'fresh',
          title: 'Fresh entry',
          timeLabel: '10:00 AM',
          iconKey: 'event',
        ),
      ]);
      service.pendingLoads[1].complete();
      await secondLoad;
      expect(controller.state.isSuccess, isTrue);
      expect(controller.entries.single.id, 'fresh');

      // Stale first load completes with an error — must NOT overwrite success.
      service.pendingLoads[0].completeError(
        const VisualScheduleException('Stale failure'),
      );
      await firstLoad;
      expect(controller.state.status, AccessibilityFeatureStatus.success);
      expect(controller.entries.single.id, 'fresh');

      // Start a third load, then dispose before it completes.
      final thirdLoad = controller.load();
      final countBeforeDispose = notifications;
      controller.dispose();

      service.pendingLoads[2].complete();
      await thirdLoad;
      expect(notifications, countBeforeDispose);
    });
  });
}
