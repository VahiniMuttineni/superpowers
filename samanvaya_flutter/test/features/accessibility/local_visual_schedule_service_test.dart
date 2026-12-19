import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/local_key_value_store.dart';
import 'package:samanvaya/features/accessibility/models/schedule_entry.dart';
import 'package:samanvaya/features/accessibility/services/local_visual_schedule_service.dart';
import 'package:samanvaya/features/accessibility/services/visual_schedule_service.dart';

class _FailingKeyValueStore implements LocalKeyValueStore {
  _FailingKeyValueStore({this.readError});

  Object? readError;
  Object? writeError;
  final Map<String, String> _data = <String, String>{};

  @override
  Future<String?> readString(String key) async {
    if (readError != null) {
      throw readError!;
    }
    return _data[key];
  }

  @override
  Future<void> writeString(String key, String value) async {
    if (writeError != null) {
      throw writeError!;
    }
    _data[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _data.remove(key);
  }
}

void main() {
  group('LocalVisualScheduleService', () {
    test(
      'seeds starter entries on first run and persists across instances',
      () async {
        final store = InMemoryKeyValueStore();
        final first = LocalVisualScheduleService(store: store);
        addTearDown(first.dispose);

        await first.load();
        expect(first.entries.value.length, 4);
        expect(
          store.entries.containsKey(
            LocalVisualScheduleService.defaultStorageKey,
          ),
          isTrue,
        );

        // Add, update, toggle, and delete then reload in a fresh instance.
        await first.save(
          const ScheduleEntry(
            id: 'custom-1',
            title: 'Evening reading',
            timeLabel: '07:00 PM',
            iconKey: 'menu_book',
            notes: 'Read 20 minutes',
            sortOrder: 10,
          ),
        );
        await first.toggleCompleted('custom-1');
        await first.remove('morning-check-in');

        final second = LocalVisualScheduleService(store: store);
        addTearDown(second.dispose);
        await second.load();

        expect(second.entries.value.length, 4);
        expect(
          second.entries.value.any((e) => e.id == 'morning-check-in'),
          isFalse,
        );
        final saved = second.entries.value.firstWhere(
          (e) => e.id == 'custom-1',
        );
        expect(saved.title, 'Evening reading');
        expect(saved.isCompleted, isTrue);
        expect(saved.notes, 'Read 20 minutes');
      },
    );

    test(
      'preserves intentionally empty schedule after deleting all entries',
      () async {
        final store = InMemoryKeyValueStore(
          <String, String>{
            LocalVisualScheduleService.defaultStorageKey: '[]',
          },
        );
        final service = LocalVisualScheduleService(store: store);
        addTearDown(service.dispose);

        await service.load();
        expect(service.entries.value, isEmpty);
        expect(service.recoveredFromCorruptData, isFalse);
      },
    );

    test(
      'recovers safely from malformed JSON, duplicate IDs, and bad fields',
      () async {
        final store = InMemoryKeyValueStore(
          <String, String>{
            LocalVisualScheduleService.defaultStorageKey: '{not-valid-json',
          },
        );
        final service = LocalVisualScheduleService(store: store);
        addTearDown(service.dispose);

        await service.load();
        expect(service.recoveredFromCorruptData, isTrue);
        expect(service.entries.value.length, 4);

        // Verify empty recovery option when corrupt.
        final corruptStore = InMemoryKeyValueStore(
          <String, String>{
            LocalVisualScheduleService.defaultStorageKey:
                '[{"id":"dup","title":"A","timeLabel":"8 AM","iconKey":"alarm"},'
                '{"id":"dup","title":"B","timeLabel":"9 AM","iconKey":"alarm"}]',
          },
        );
        final emptyRecovery = LocalVisualScheduleService(
          store: corruptStore,
          resetToStarterOnCorrupt: false,
        );
        addTearDown(emptyRecovery.dispose);

        await emptyRecovery.load();
        expect(emptyRecovery.recoveredFromCorruptData, isTrue);
        expect(emptyRecovery.entries.value, isEmpty);
      },
    );

    test('sorts entries deterministically by sortOrder then id', () async {
      final store = InMemoryKeyValueStore(
        <String, String>{LocalVisualScheduleService.defaultStorageKey: '[]'},
      );
      final service = LocalVisualScheduleService(store: store);
      addTearDown(service.dispose);

      await service.save(
        const ScheduleEntry(
          id: 'z',
          title: 'Last tie',
          timeLabel: '10:00 AM',
          iconKey: 'event',
          sortOrder: 1,
        ),
      );
      await service.save(
        const ScheduleEntry(
          id: 'a',
          title: 'First tie',
          timeLabel: '09:00 AM',
          iconKey: 'event',
          sortOrder: 1,
        ),
      );
      await service.save(
        const ScheduleEntry(
          id: 'early',
          title: 'Earliest',
          timeLabel: '08:00 AM',
          iconKey: 'alarm',
          sortOrder: 0,
        ),
      );

      expect(
        service.entries.value.map((e) => e.id).toList(),
        <String>['early', 'a', 'z'],
      );
    });

    test(
      'rolls back in-memory state when write fails and maps platform errors',
      () async {
        final store = _FailingKeyValueStore();
        final service = LocalVisualScheduleService(store: store);
        addTearDown(service.dispose);

        await service.load();
        final originalCount = service.entries.value.length;

        store.writeError = Exception('disk full');
        await expectLater(
          service.save(
            const ScheduleEntry(
              id: 'fail-write',
              title: 'Should roll back',
              timeLabel: '11:00 AM',
              iconKey: 'event',
            ),
          ),
          throwsA(isA<VisualScheduleException>()),
        );
        expect(service.entries.value.length, originalCount);
        expect(
          service.entries.value.any((e) => e.id == 'fail-write'),
          isFalse,
        );

        final missingPluginStore = _FailingKeyValueStore(
          readError: MissingPluginException('missing'),
        );
        final unavailableService = LocalVisualScheduleService(
          store: missingPluginStore,
        );
        addTearDown(unavailableService.dispose);

        await expectLater(
          unavailableService.load(),
          throwsA(isA<VisualScheduleUnavailableException>()),
        );
      },
    );
  });
}
