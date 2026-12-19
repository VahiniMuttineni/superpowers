import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/accessibility/models/schedule_entry.dart';
import 'package:samanvaya/features/accessibility/services/visual_schedule_service.dart';

void main() {
  group('MockVisualScheduleService', () {
    test('loads deterministic starter entries in populated scenario', () async {
      final service = MockVisualScheduleService();
      addTearDown(service.dispose);

      await service.load();
      expect(service.entries.value.length, 4);
      expect(service.entries.value.first.sortOrder, 0);
      expect(service.entries.value.last.isCompleted, isTrue);
    });

    test('supports empty, error, and unavailable scenarios', () async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.empty,
      );
      addTearDown(service.dispose);

      await service.load();
      expect(service.entries.value, isEmpty);

      service.scenario = MockVisualScheduleScenario.error;
      await expectLater(
        service.load(),
        throwsA(isA<VisualScheduleException>()),
      );

      service.scenario = MockVisualScheduleScenario.unavailable;
      await expectLater(
        service.load(),
        throwsA(isA<VisualScheduleUnavailableException>()),
      );
    });

    test('saves, sorts, updates, toggles, and removes entries', () async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.empty,
      );
      addTearDown(service.dispose);

      await service.load();
      await service.save(
        const ScheduleEntry(
          id: 'b',
          title: 'Second task',
          timeLabel: '11:00 AM',
          iconKey: 'event',
          sortOrder: 2,
        ),
      );
      await service.save(
        const ScheduleEntry(
          id: 'a',
          title: '  First task  ',
          timeLabel: '09:00 AM',
          iconKey: 'alarm',
          notes: '   ',
          sortOrder: 1,
        ),
      );

      expect(service.entries.value.map((e) => e.id).toList(), <String>[
        'a',
        'b',
      ]);
      expect(service.entries.value.first.title, 'First task');
      expect(service.entries.value.first.notes, isNull);

      await service.save(
        service.entries.value.first.copyWith(title: 'Updated first'),
      );
      expect(service.entries.value.first.title, 'Updated first');

      await service.toggleCompleted('a');
      expect(service.entries.value.first.isCompleted, isTrue);
      await service.toggleCompleted('a');
      expect(service.entries.value.first.isCompleted, isFalse);

      await service.remove('a');
      expect(service.entries.value.map((e) => e.id).toList(), <String>['b']);
    });

    test('throws on invalid entries, missing IDs, and error writes', () async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.empty,
      );
      addTearDown(service.dispose);

      await expectLater(
        service.save(
          const ScheduleEntry(
            id: 'bad',
            title: '',
            timeLabel: '08:00 AM',
            iconKey: 'alarm',
          ),
        ),
        throwsA(isA<VisualScheduleException>()),
      );
      await expectLater(
        service.toggleCompleted('missing'),
        throwsA(isA<VisualScheduleException>()),
      );
      await expectLater(
        service.remove('missing'),
        throwsA(isA<VisualScheduleException>()),
      );

      service.scenario = MockVisualScheduleScenario.unavailable;
      await expectLater(
        service.save(
          const ScheduleEntry(
            id: 'x',
            title: 'Valid title',
            timeLabel: '08:00 AM',
            iconKey: 'alarm',
          ),
        ),
        throwsA(isA<VisualScheduleUnavailableException>()),
      );
    });
  });
}
