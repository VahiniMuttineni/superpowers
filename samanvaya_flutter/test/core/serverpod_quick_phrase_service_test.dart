import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/local_key_value_store.dart';
import 'package:samanvaya/core/services/quick_phrase_service.dart';
import 'package:samanvaya/core/services/serverpod_quick_phrase_service.dart';
import 'package:samanvaya_client/samanvaya_client.dart' as sp;

final _userA = sp.UuidValue.fromString('00000000-0000-4000-8000-000000000001');
final _userB = sp.UuidValue.fromString('00000000-0000-4000-8000-000000000002');
final _t0 = DateTime.utc(2026, 12, 19, 10);

class _FakeQuickPhraseGateway implements QuickPhraseGateway {
  _FakeQuickPhraseGateway(this.activeUserIdProvider);

  final String? Function() activeUserIdProvider;
  final Map<String, List<sp.QuickPhrase>> _rowsByUser = {};
  int _nextId = 1;
  Object? nextError;

  List<sp.QuickPhrase> _rowsForCurrentUser() {
    final userId = activeUserIdProvider()!;
    return _rowsByUser.putIfAbsent(userId, () => <sp.QuickPhrase>[]);
  }

  void seed(String userId, List<sp.QuickPhrase> rows) {
    _rowsByUser[userId] = List<sp.QuickPhrase>.of(rows);
  }

  @override
  Future<List<sp.QuickPhrase>> listMyPhrases({String? category}) async {
    final error = nextError;
    if (error != null) throw error;
    final rows = _rowsForCurrentUser();
    final filtered = category == null
        ? List<sp.QuickPhrase>.of(rows)
        : rows.where((r) => r.category == category).toList();
    return filtered;
  }

  @override
  Future<sp.QuickPhrase> createPhrase(sp.QuickPhraseInput input) async {
    final error = nextError;
    if (error != null) throw error;
    final userId = sp.UuidValue.fromString(activeUserIdProvider()!);
    final row = sp.QuickPhrase(
      id: _nextId++,
      authUserId: userId,
      label: input.label,
      phraseText: input.phraseText,
      category: input.category,
      locale: input.locale,
      sortOrder: input.sortOrder,
      isFavorite: input.isFavorite,
      createdAt: _t0,
      updatedAt: _t0,
    );
    _rowsForCurrentUser().add(row);
    return row;
  }

  @override
  Future<sp.QuickPhrase> updatePhrase(int id, sp.QuickPhraseInput input) async {
    final error = nextError;
    if (error != null) throw error;
    final rows = _rowsForCurrentUser();
    final index = rows.indexWhere((r) => r.id == id);
    if (index == -1) {
      throw sp.QuickPhraseApiNotFoundException(id: id);
    }
    final updated = rows[index].copyWith(
      label: input.label,
      phraseText: input.phraseText,
      category: input.category,
      locale: input.locale,
      sortOrder: input.sortOrder,
      isFavorite: input.isFavorite,
      updatedAt: _t0.add(const Duration(minutes: 1)),
    );
    rows[index] = updated;
    return updated;
  }

  @override
  Future<void> deletePhrase(int id) async {
    final error = nextError;
    if (error != null) throw error;
    final rows = _rowsForCurrentUser();
    final index = rows.indexWhere((r) => r.id == id);
    if (index == -1) {
      throw sp.QuickPhraseApiNotFoundException(id: id);
    }
    rows.removeAt(index);
  }
}

void main() {
  group('ServerpodQuickPhraseService', () {
    test(
      'performs authenticated CRUD with canonical ordering and category filter',
      () async {
        final store = InMemoryKeyValueStore();
        final gateway = _FakeQuickPhraseGateway(() => _userA.uuid);
        final service = ServerpodQuickPhraseService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        await service.load();
        expect(service.phrases.value, isEmpty);

        final p1 = await service.add(
          const QuickPhraseDraft(
            label: 'Water',
            phraseText: 'Water please.',
            category: 'needs',
            sortOrder: 2,
          ),
        );
        final p2 = await service.add(
          const QuickPhraseDraft(
            label: 'Help',
            phraseText: 'Please help me.',
            category: 'needs',
            sortOrder: 5,
            isFavorite: true,
          ),
        );
        await service.add(
          const QuickPhraseDraft(
            label: 'Hello',
            phraseText: 'Hello there.',
            category: 'greetings',
            sortOrder: 0,
          ),
        );

        expect(p1.isSynced, isTrue);
        expect(p2.isSynced, isTrue);
        // Canonical order: favorite first, then sortOrder ASC, then id ASC.
        expect(
          service.phrases.value.map((p) => p.label).toList(),
          ['Help', 'Hello', 'Water'],
        );

        await service.load(category: 'needs');
        expect(
          service.phrases.value.map((p) => p.label).toList(),
          ['Help', 'Water'],
        );

        await service.load();
        expect(service.phrases.value.length, 3);

        final updated = await service.update(
          p1.id,
          const QuickPhraseDraft(
            label: 'Warm Water',
            phraseText: 'Warm water please.',
            category: 'needs',
            sortOrder: 1,
            isFavorite: true,
          ),
        );
        expect(updated.isSynced, isTrue);
        expect(updated.label, 'Warm Water');

        await service.remove(p2.id);
        expect(
          service.phrases.value.map((p) => p.label).toList(),
          ['Warm Water', 'Hello'],
        );
      },
    );

    test('maps server exceptions to Flutter contract exceptions', () async {
      final store = InMemoryKeyValueStore();
      final gateway = _FakeQuickPhraseGateway(() => _userA.uuid);
      final service = ServerpodQuickPhraseService(
        gateway: gateway,
        store: store,
        authUserIdProvider: () => _userA.uuid,
      );
      addTearDown(service.dispose);

      gateway.nextError = sp.QuickPhraseApiValidationException(
        field: 'label',
        message: 'Bad label',
      );
      await expectLater(
        () => service.add(
          const QuickPhraseDraft(label: 'Ok', phraseText: 'Valid phrase'),
        ),
        throwsA(
          isA<QuickPhraseValidationException>()
              .having((e) => e.field, 'field', 'label')
              .having((e) => e.message, 'message', 'Bad label'),
        ),
      );

      gateway.nextError = sp.QuickPhraseApiLimitException(maxCount: 100);
      await expectLater(
        () => service.add(
          const QuickPhraseDraft(label: 'Ok', phraseText: 'Valid phrase'),
        ),
        throwsA(
          isA<QuickPhraseLimitException>().having(
            (e) => e.maxCount,
            'maxCount',
            100,
          ),
        ),
      );

      gateway.nextError = null;
      await expectLater(
        () => service.update(
          999,
          const QuickPhraseDraft(label: 'Ok', phraseText: 'Valid phrase'),
        ),
        throwsA(isA<QuickPhraseNotFoundException>()),
      );
      await expectLater(
        () => service.remove(999),
        throwsA(isA<QuickPhraseNotFoundException>()),
      );
    });

    test(
      'network failure never marks phrases synced or substitutes mocks',
      () async {
        final store = InMemoryKeyValueStore();
        final gateway = _FakeQuickPhraseGateway(() => _userA.uuid);
        final service = ServerpodQuickPhraseService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        await service.load();
        gateway.nextError = Exception('network error');

        await expectLater(
          () => service.add(
            const QuickPhraseDraft(label: 'Water', phraseText: 'Water please.'),
          ),
          throwsException,
        );
        expect(service.phrases.value, isEmpty);

        await expectLater(service.load, throwsException);
        expect(service.phrases.value, isEmpty);
      },
    );

    test('isolates cached phrases per user across auth switches', () async {
      final authUserNotifier = ValueNotifier<String?>(_userA.uuid);
      addTearDown(authUserNotifier.dispose);

      final store = InMemoryKeyValueStore();
      final gateway = _FakeQuickPhraseGateway(() => authUserNotifier.value);
      gateway.seed(_userA.uuid, [
        sp.QuickPhrase(
          id: 1,
          authUserId: _userA,
          label: 'Alpha',
          phraseText: 'User A phrase',
          createdAt: _t0,
          updatedAt: _t0,
        ),
      ]);
      gateway.seed(_userB.uuid, [
        sp.QuickPhrase(
          id: 2,
          authUserId: _userB,
          label: 'Beta',
          phraseText: 'User B phrase',
          createdAt: _t0,
          updatedAt: _t0,
        ),
      ]);

      final service = ServerpodQuickPhraseService(
        gateway: gateway,
        store: store,
        authUserIdProvider: () => authUserNotifier.value,
        authChanges: authUserNotifier,
      );
      addTearDown(service.dispose);

      await service.load();
      expect(service.phrases.value.map((p) => p.label), ['Alpha']);

      // Switch to User B -> immediately clears User A and loads User B.
      authUserNotifier.value = _userB.uuid;
      expect(service.phrases.value, isEmpty);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(service.phrases.value.map((p) => p.label), ['Beta']);

      // Logout -> guest starts empty with zero leakage.
      authUserNotifier.value = null;
      await Future<void>.delayed(Duration.zero);
      expect(service.phrases.value, isEmpty);

      final guestItem = await service.add(
        const QuickPhraseDraft(label: 'Guest', phraseText: 'Guest phrase'),
      );
      expect(guestItem.isSynced, isFalse);
      expect(
        store.entries.keys,
        containsAll([
          ServerpodQuickPhraseService.guestCacheKey,
          ServerpodQuickPhraseService.cacheKeyForUser(_userA.uuid),
          ServerpodQuickPhraseService.cacheKeyForUser(_userB.uuid),
        ]),
      );
    });

    test(
      'retains honest offline failures for authenticated update and remove '
      'without queuing mutations',
      () async {
        final store = InMemoryKeyValueStore();
        final gateway = _FakeQuickPhraseGateway(() => _userA.uuid);
        final service = ServerpodQuickPhraseService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        final created = await service.add(
          const QuickPhraseDraft(label: 'Water', phraseText: 'Water please.'),
        );
        gateway.nextError = Exception('offline');

        await expectLater(
          () => service.update(
            created.id,
            const QuickPhraseDraft(label: 'Juice', phraseText: 'Juice please.'),
          ),
          throwsException,
        );
        expect(service.phrases.value.single.label, 'Water');
        expect(service.phrases.value.single.isSynced, isTrue);

        await expectLater(() => service.remove(created.id), throwsException);
        expect(service.phrases.value.length, 1);
      },
    );

    test(
      'ignores stale in-flight load and add responses after auth switch '
      '(including A -> B -> A)',
      () async {
        final authUserNotifier = ValueNotifier<String?>(_userA.uuid);
        addTearDown(authUserNotifier.dispose);
        final store = InMemoryKeyValueStore();
        final staleListStarted = Completer<void>();
        final staleListCompleter = Completer<List<sp.QuickPhrase>>();
        final staleAddCompleter = Completer<sp.QuickPhrase>();
        var listCalls = 0;

        final gateway = _CompletingQuickPhraseGateway(
          onList: ({String? category}) {
            listCalls++;
            if (listCalls == 1) {
              staleListStarted.complete();
              return staleListCompleter.future;
            }
            return Future.value([
              sp.QuickPhrase(
                id: authUserNotifier.value == _userB.uuid ? 20 : 10,
                authUserId: sp.UuidValue.fromString(authUserNotifier.value!),
                label: authUserNotifier.value == _userB.uuid ? 'UserB' : 'NewA',
                phraseText: 'Current session phrase',
                createdAt: _t0,
                updatedAt: _t0,
              ),
            ]);
          },
          onCreate: (input) => staleAddCompleter.future,
        );

        final service = ServerpodQuickPhraseService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => authUserNotifier.value,
          authChanges: authUserNotifier,
        );
        addTearDown(service.dispose);

        final staleLoad = service.load();
        await staleListStarted.future;
        final staleAdd = service.add(
          const QuickPhraseDraft(label: 'StaleA', phraseText: 'Old A phrase'),
        );

        // Switch A -> B -> A while stale requests are still in flight.
        authUserNotifier.value = _userB.uuid;
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(service.phrases.value.map((p) => p.label), ['UserB']);

        authUserNotifier.value = _userA.uuid;
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(service.phrases.value.map((p) => p.label), ['NewA']);

        staleListCompleter.complete([
          sp.QuickPhrase(
            id: 1,
            authUserId: _userA,
            label: 'StaleListA',
            phraseText: 'Should be ignored',
            createdAt: _t0,
            updatedAt: _t0,
          ),
        ]);
        staleAddCompleter.complete(
          sp.QuickPhrase(
            id: 2,
            authUserId: _userA,
            label: 'StaleA',
            phraseText: 'Old A phrase',
            createdAt: _t0,
            updatedAt: _t0,
          ),
        );
        await staleLoad;
        await staleAdd;

        expect(service.phrases.value.map((p) => p.label), ['NewA']);
        final cachedA =
            store.entries[ServerpodQuickPhraseService.cacheKeyForUser(
              _userA.uuid,
            )]!;
        expect(cachedA, contains('NewA'));
        expect(cachedA, isNot(contains('StaleListA')));
        expect(cachedA, isNot(contains('StaleA')));
      },
    );
  });
}

class _CompletingQuickPhraseGateway implements QuickPhraseGateway {
  _CompletingQuickPhraseGateway({this.onList, this.onCreate});

  final Future<List<sp.QuickPhrase>> Function({String? category})? onList;
  final Future<sp.QuickPhrase> Function(sp.QuickPhraseInput input)? onCreate;

  @override
  Future<List<sp.QuickPhrase>> listMyPhrases({String? category}) =>
      onList != null ? onList!(category: category) : Future.value(const []);

  @override
  Future<sp.QuickPhrase> createPhrase(sp.QuickPhraseInput input) =>
      onCreate!(input);

  @override
  Future<sp.QuickPhrase> updatePhrase(int id, sp.QuickPhraseInput input) =>
      throw UnimplementedError();

  @override
  Future<void> deletePhrase(int id) => throw UnimplementedError();
}
