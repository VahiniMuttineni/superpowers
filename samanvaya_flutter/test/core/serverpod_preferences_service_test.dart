import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/local_key_value_store.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/core/services/serverpod_preferences_service.dart';
import 'package:samanvaya_client/samanvaya_client.dart' as sp;

class _FakePreferencesGateway implements UserPreferencesGateway {
  _FakePreferencesGateway({this.serverRow});

  sp.UserPreferences? serverRow;
  Object? nextError;
  bool forceConflict = false;
  int getCalls = 0;
  int saveCalls = 0;
  int resetCalls = 0;
  int? lastExpectedVersion;
  sp.UserPreferencesInput? lastInput;

  @override
  Future<sp.UserPreferences> getMyPreferences() async {
    getCalls++;
    final error = nextError;
    if (error != null) throw error;
    final row = serverRow ?? _makeRow(version: 1);
    serverRow = row;
    return row;
  }

  @override
  Future<sp.UserPreferencesSaveResult> saveMyPreferences(
    sp.UserPreferencesInput input,
    int? expectedVersion,
  ) async {
    saveCalls++;
    lastInput = input;
    lastExpectedVersion = expectedVersion;
    final error = nextError;
    if (error != null) throw error;

    final existing = serverRow;
    if (forceConflict) {
      final latest = existing ?? _makeRow(version: 1);
      serverRow = latest;
      return sp.UserPreferencesSaveResult(conflict: true, preferences: latest);
    }

    if (existing == null) {
      if (expectedVersion != null) {
        final initialized = _makeRow(version: 1);
        serverRow = initialized;
        return sp.UserPreferencesSaveResult(
          conflict: true,
          preferences: initialized,
        );
      }
      final created = _makeRowFromInput(input, version: 1);
      serverRow = created;
      return sp.UserPreferencesSaveResult(
        conflict: false,
        preferences: created,
      );
    }

    if (expectedVersion == null || expectedVersion != existing.version) {
      return sp.UserPreferencesSaveResult(
        conflict: true,
        preferences: existing,
      );
    }

    final updated = _makeRowFromInput(input, version: existing.version + 1);
    serverRow = updated;
    return sp.UserPreferencesSaveResult(conflict: false, preferences: updated);
  }

  @override
  Future<sp.UserPreferencesSaveResult> resetMyPreferences(
    int? expectedVersion,
  ) async {
    resetCalls++;
    lastExpectedVersion = expectedVersion;
    final error = nextError;
    if (error != null) throw error;

    final existing = serverRow ?? _makeRow(version: 1);
    if (expectedVersion == null || expectedVersion != existing.version) {
      return sp.UserPreferencesSaveResult(
        conflict: true,
        preferences: existing,
      );
    }

    final resetRow = _makeRow(version: existing.version + 1);
    serverRow = resetRow;
    return sp.UserPreferencesSaveResult(conflict: false, preferences: resetRow);
  }
}

final _userA = sp.UuidValue.fromString('00000000-0000-4000-8000-000000000001');
final _userB = sp.UuidValue.fromString('00000000-0000-4000-8000-000000000002');
final _t0 = DateTime.utc(2026, 12, 19, 10);

sp.UserPreferences _makeRow({
  sp.UuidValue? authUserId,
  String preferredLanguage = 'en',
  String? voiceLocale,
  double textScale = 1.0,
  bool highContrast = false,
  bool reduceMotion = false,
  bool sensoryFriendlyMode = false,
  bool simplifiedLayout = false,
  bool captionsEnabled = true,
  bool audioAlertsEnabled = true,
  bool hapticAlertsEnabled = true,
  bool visualAlertsEnabled = true,
  int version = 1,
}) {
  return sp.UserPreferences(
    id: 1,
    authUserId: authUserId ?? _userA,
    preferredLanguage: preferredLanguage,
    voiceLocale: voiceLocale,
    textScale: textScale,
    highContrast: highContrast,
    reduceMotion: reduceMotion,
    sensoryFriendlyMode: sensoryFriendlyMode,
    simplifiedLayout: simplifiedLayout,
    captionsEnabled: captionsEnabled,
    audioAlertsEnabled: audioAlertsEnabled,
    hapticAlertsEnabled: hapticAlertsEnabled,
    visualAlertsEnabled: visualAlertsEnabled,
    version: version,
    createdAt: _t0,
    updatedAt: _t0.add(Duration(minutes: version)),
  );
}

sp.UserPreferences _makeRowFromInput(
  sp.UserPreferencesInput input, {
  required int version,
}) {
  return _makeRow(
    preferredLanguage: input.preferredLanguage,
    voiceLocale: input.voiceLocale,
    textScale: input.textScale,
    highContrast: input.highContrast,
    reduceMotion: input.reduceMotion,
    sensoryFriendlyMode: input.sensoryFriendlyMode,
    simplifiedLayout: input.simplifiedLayout,
    captionsEnabled: input.captionsEnabled,
    audioAlertsEnabled: input.audioAlertsEnabled,
    hapticAlertsEnabled: input.hapticAlertsEnabled,
    visualAlertsEnabled: input.visualAlertsEnabled,
    version: version,
  );
}

void main() {
  group('ServerpodPreferencesService', () {
    test('maps Serverpod model fields to draft and snapshot', () {
      final model = _makeRow(
        preferredLanguage: 'en-IN',
        voiceLocale: 'hi-IN',
        textScale: 1.4,
        highContrast: true,
        reduceMotion: true,
        sensoryFriendlyMode: true,
        simplifiedLayout: true,
        captionsEnabled: false,
        audioAlertsEnabled: false,
        hapticAlertsEnabled: true,
        visualAlertsEnabled: true,
        version: 4,
      );

      final snapshot = ServerpodPreferencesService.snapshotFromModel(model);
      expect(snapshot.version, 4);
      expect(snapshot.values.preferredLanguage, 'en-IN');
      expect(snapshot.values.voiceLocale, 'hi-IN');
      expect(snapshot.values.textScale, 1.4);
      expect(snapshot.values.highContrast, isTrue);
      expect(snapshot.values.reduceMotion, isTrue);
      expect(snapshot.values.sensoryFriendlyMode, isTrue);
      expect(snapshot.values.simplifiedLayout, isTrue);
      expect(snapshot.values.captionsEnabled, isFalse);
      expect(snapshot.values.audioAlertsEnabled, isFalse);
      expect(snapshot.values.hapticAlertsEnabled, isTrue);
      expect(snapshot.values.visualAlertsEnabled, isTrue);
      expect(snapshot.createdAt, _t0);
      expect(snapshot.updatedAt, _t0.add(const Duration(minutes: 4)));
    });

    test('guest mode persists locally and never calls RPC gateway', () async {
      final gateway = _FakePreferencesGateway();
      final store = InMemoryKeyValueStore();
      final service = ServerpodPreferencesService(
        gateway: gateway,
        store: store,
        authUserIdProvider: () => null,
      );
      addTearDown(service.dispose);

      await service.load();
      await service.update(
        const UserPreferencesDraft(highContrast: true, textScale: 1.3),
      );
      await service.syncWithServer();

      expect(gateway.getCalls, 0);
      expect(gateway.saveCalls, 0);
      expect(service.state.value.current.highContrast, isTrue);
      expect(service.state.value.baseServerVersion, isNull);
      expect(store.entries.keys, [ServerpodPreferencesService.guestCacheKey]);

      final cachedJson = store.entries.values.single;
      expect(cachedJson.toLowerCase(), isNot(contains('password')));
      expect(cachedJson.toLowerCase(), isNot(contains('token')));
    });

    test(
      'loads from server, caches per user, and saves with version',
      () async {
        final gateway = _FakePreferencesGateway(
          serverRow: _makeRow(highContrast: true, version: 2),
        );
        final store = InMemoryKeyValueStore();
        final service = ServerpodPreferencesService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        await service.load();
        expect(service.state.value.baseServerVersion, 2);
        expect(service.state.value.current.highContrast, isTrue);
        expect(service.state.value.isDirty, isFalse);

        await service.update(
          service.state.value.current.copyWith(sensoryFriendlyMode: true),
        );
        expect(service.state.value.isDirty, isTrue);

        await service.syncWithServer();
        expect(gateway.lastExpectedVersion, 2);
        expect(service.state.value.baseServerVersion, 3);
        expect(service.state.value.isDirty, isFalse);
        expect(service.state.value.current.sensoryFriendlyMode, isTrue);
        expect(
          store.entries.containsKey(
            ServerpodPreferencesService.cacheKeyForUser(_userA.uuid),
          ),
          isTrue,
        );
      },
    );

    test(
      'preserves unsynced edits across network failure and retries cleanly',
      () async {
        final gateway = _FakePreferencesGateway(
          serverRow: _makeRow(version: 1),
        );
        final store = InMemoryKeyValueStore();
        final service = ServerpodPreferencesService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        await service.load();
        await service.update(const UserPreferencesDraft(reduceMotion: true));

        gateway.nextError = Exception('network unavailable');
        await service.syncWithServer();

        expect(service.state.value.isDirty, isTrue);
        expect(service.state.value.current.reduceMotion, isTrue);
        expect(service.state.value.baseServerVersion, 1);
        expect(service.state.value.errorMessage, isNotNull);

        gateway.nextError = null;
        await service.syncWithServer();

        expect(service.state.value.isDirty, isFalse);
        expect(service.state.value.baseServerVersion, 2);
        expect(service.state.value.current.reduceMotion, isTrue);
        expect(service.state.value.errorMessage, isNull);
      },
    );

    test(
      'detects optimistic-concurrency conflict and supports both resolutions',
      () async {
        final gateway = _FakePreferencesGateway(
          serverRow: _makeRow(version: 1),
        );
        final store = InMemoryKeyValueStore();
        final service = ServerpodPreferencesService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        await service.load();
        await service.update(const UserPreferencesDraft(textScale: 1.5));

        // Another device saves version 2.
        gateway.serverRow = _makeRow(
          preferredLanguage: 'en-GB',
          textScale: 1.2,
          version: 2,
        );

        await service.syncWithServer();
        expect(service.state.value.hasConflict, isTrue);
        expect(service.state.value.isDirty, isTrue);
        expect(service.state.value.current.textScale, 1.5);
        expect(service.state.value.conflictServerCopy!.version, 2);
        expect(
          service.state.value.conflictServerCopy!.values.preferredLanguage,
          'en-GB',
        );

        // Keep local edits -> sends expectedVersion = 2 -> server v3.
        await service.resolveConflict(keepLocal: true);
        expect(gateway.lastExpectedVersion, 2);
        expect(service.state.value.hasConflict, isFalse);
        expect(service.state.value.isDirty, isFalse);
        expect(service.state.value.baseServerVersion, 3);
        expect(service.state.value.current.textScale, 1.5);

        // Trigger another conflict and accept server copy.
        await service.update(
          const UserPreferencesDraft(simplifiedLayout: true),
        );
        gateway.serverRow = _makeRow(highContrast: true, version: 4);
        await service.syncWithServer();
        expect(service.state.value.hasConflict, isTrue);

        await service.resolveConflict(keepLocal: false);
        expect(service.state.value.hasConflict, isFalse);
        expect(service.state.value.isDirty, isFalse);
        expect(service.state.value.baseServerVersion, 4);
        expect(service.state.value.current.highContrast, isTrue);
        expect(service.state.value.current.simplifiedLayout, isFalse);
      },
    );

    test(
      'maps server validation exception to PreferencesValidationException',
      () async {
        final gateway = _FakePreferencesGateway(
          serverRow: _makeRow(version: 1),
        );
        final store = InMemoryKeyValueStore();
        final service = ServerpodPreferencesService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        await service.load();
        await service.update(const UserPreferencesDraft(textScale: 1.2));
        gateway.nextError = sp.UserPreferencesValidationException(
          field: 'textScale',
          message: 'Server rejected textScale.',
        );

        await expectLater(
          service.syncWithServer,
          throwsA(
            isA<PreferencesValidationException>()
                .having((e) => e.field, 'field', 'textScale')
                .having(
                  (e) => e.message,
                  'message',
                  'Server rejected textScale.',
                ),
          ),
        );
        expect(service.state.value.isDirty, isTrue);
      },
    );

    test(
      'resetToDefaults honors expectedVersion and keeps dirty state on failure',
      () async {
        final gateway = _FakePreferencesGateway(
          serverRow: _makeRow(highContrast: true, version: 2),
        );
        final store = InMemoryKeyValueStore();
        final service = ServerpodPreferencesService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        await service.load();
        gateway.nextError = Exception('offline');
        await service.resetToDefaults();
        expect(service.state.value.current.highContrast, isFalse);
        expect(service.state.value.isDirty, isTrue);
        expect(service.state.value.errorMessage, isNotNull);

        gateway.nextError = null;
        await service.resetToDefaults();
        expect(gateway.lastExpectedVersion, 2);
        expect(service.state.value.isDirty, isFalse);
        expect(service.state.value.baseServerVersion, 3);
      },
    );

    test(
      'keeps guest preferences strictly separate and isolates cache per user '
      'across logout and user switch',
      () async {
        final authUserNotifier = ValueNotifier<String?>(null);
        addTearDown(authUserNotifier.dispose);

        final gateway = _FakePreferencesGateway(
          serverRow: _makeRow(
            authUserId: _userA,
            captionsEnabled: true,
            highContrast: false,
            version: 1,
          ),
        );
        final store = InMemoryKeyValueStore();
        final service = ServerpodPreferencesService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => authUserNotifier.value,
          authChanges: authUserNotifier,
        );
        addTearDown(service.dispose);

        // Guest makes local edits.
        await service.load();
        await service.update(
          const UserPreferencesDraft(captionsEnabled: false),
        );
        expect(service.state.value.current.captionsEnabled, isFalse);

        // Guest -> User A must NOT transfer guest edits into User A.
        authUserNotifier.value = _userA.uuid;
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(gateway.saveCalls, 0);
        expect(service.state.value.current.captionsEnabled, isTrue);
        expect(service.state.value.baseServerVersion, 1);

        // User A -> logout clears User A version/state and preserves guest edits.
        authUserNotifier.value = null;
        await Future<void>.delayed(Duration.zero);
        expect(service.state.value.baseServerVersion, isNull);
        expect(service.state.value.current.captionsEnabled, isFalse);
        expect(service.state.value.isDirty, isTrue);

        // Guest -> User B also must NOT transfer guest edits into User B.
        gateway.serverRow = _makeRow(
          authUserId: _userB,
          captionsEnabled: true,
          highContrast: true,
          version: 7,
        );
        authUserNotifier.value = _userB.uuid;
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(gateway.saveCalls, 0);
        expect(service.state.value.baseServerVersion, 7);
        expect(service.state.value.current.highContrast, isTrue);
        expect(service.state.value.current.captionsEnabled, isTrue);

        expect(
          store.entries.keys,
          containsAll([
            ServerpodPreferencesService.guestCacheKey,
            ServerpodPreferencesService.cacheKeyForUser(_userA.uuid),
            ServerpodPreferencesService.cacheKeyForUser(_userB.uuid),
          ]),
        );
      },
    );

    test(
      'ignores stale in-flight preferences responses after auth switch '
      '(including A -> B -> A)',
      () async {
        final authUserNotifier = ValueNotifier<String?>(_userA.uuid);
        addTearDown(authUserNotifier.dispose);

        final firstGetStarted = Completer<void>();
        final firstGetCompleter = Completer<sp.UserPreferences>();
        var callCount = 0;
        final gateway = _CompletingPreferencesGateway(
          onGet: () {
            callCount++;
            if (callCount == 1) {
              firstGetStarted.complete();
              return firstGetCompleter.future;
            }
            return Future.value(
              _makeRow(
                authUserId: sp.UuidValue.fromString(authUserNotifier.value!),
                highContrast: authUserNotifier.value == _userB.uuid,
                version: authUserNotifier.value == _userB.uuid ? 9 : 3,
              ),
            );
          },
        );
        final store = InMemoryKeyValueStore();
        final service = ServerpodPreferencesService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => authUserNotifier.value,
          authChanges: authUserNotifier,
        );
        addTearDown(service.dispose);

        // Start slow fetch for User A (epoch 0) and wait until it is in flight.
        final staleLoad = service.load();
        await firstGetStarted.future;

        // Switch A -> B -> A while first request is still in flight.
        authUserNotifier.value = _userB.uuid;
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(service.state.value.baseServerVersion, 9);
        expect(service.state.value.current.highContrast, isTrue);

        authUserNotifier.value = _userA.uuid;
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(service.state.value.baseServerVersion, 3);
        expect(service.state.value.current.highContrast, isFalse);

        // Stale response for first A session arrives with old version/values.
        firstGetCompleter.complete(
          _makeRow(
            authUserId: _userA,
            highContrast: true,
            textScale: 1.9,
            version: 1,
          ),
        );
        await staleLoad;

        // Current User A session and cache must be completely untouched.
        expect(service.state.value.baseServerVersion, 3);
        expect(service.state.value.current.highContrast, isFalse);
        expect(service.state.value.current.textScale, 1.0);
        final cachedA =
            jsonDecode(
                  store.entries[ServerpodPreferencesService.cacheKeyForUser(
                    _userA.uuid,
                  )]!,
                )
                as Map<String, dynamic>;
        expect(cachedA['baseServerVersion'], 3);
      },
    );

    test(
      'preserves newer local edit made during in-flight getMyPreferences '
      'without advancing baseServerVersion',
      () async {
        final getCompleter = Completer<sp.UserPreferences>();
        final gateway = _CompletingPreferencesGateway(
          onGet: () => getCompleter.future,
        );
        final store = InMemoryKeyValueStore();
        final service = ServerpodPreferencesService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        final inFlight = service.syncWithServer();
        await service.update(const UserPreferencesDraft(textScale: 1.6));

        getCompleter.complete(
          _makeRow(textScale: 1.0, highContrast: true, version: 5),
        );
        await inFlight;

        expect(service.state.value.current.textScale, 1.6);
        expect(service.state.value.current.highContrast, isFalse);
        expect(service.state.value.isDirty, isTrue);
        expect(service.state.value.isSyncing, isFalse);
        // baseServerVersion stays null (not 5) so next sync detects conflict.
        expect(service.state.value.baseServerVersion, isNull);
      },
    );

    test(
      'preserves newer local edit made during in-flight saveMyPreferences and '
      'rebases onto confirmed server version',
      () async {
        final saveCompleter = Completer<sp.UserPreferencesSaveResult>();
        final gateway = _CompletingPreferencesGateway(
          onGet: () async => _makeRow(version: 1),
          onSave: (input, expectedVersion) => saveCompleter.future,
        );
        final store = InMemoryKeyValueStore();
        final service = ServerpodPreferencesService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        await service.load();
        await service.update(const UserPreferencesDraft(reduceMotion: true));

        final inFlight = service.syncWithServer();
        // User makes a newer edit before save(reduceMotion: true) returns.
        await service.update(
          const UserPreferencesDraft(reduceMotion: true, textScale: 1.5),
        );

        saveCompleter.complete(
          sp.UserPreferencesSaveResult(
            conflict: false,
            preferences: _makeRow(
              reduceMotion: true,
              textScale: 1.0,
              version: 2,
            ),
          ),
        );
        await inFlight;

        expect(service.state.value.current.reduceMotion, isTrue);
        expect(service.state.value.current.textScale, 1.5);
        expect(service.state.value.isDirty, isTrue);
        expect(service.state.value.isSyncing, isFalse);
        expect(service.state.value.baseServerVersion, 2);
      },
    );

    test(
      'preserves newer local edit made during in-flight resetToDefaults',
      () async {
        final resetCompleter = Completer<sp.UserPreferencesSaveResult>();
        final gateway = _CompletingPreferencesGateway(
          onGet: () async => _makeRow(highContrast: true, version: 2),
          onReset: (expectedVersion) => resetCompleter.future,
        );
        final store = InMemoryKeyValueStore();
        final service = ServerpodPreferencesService(
          gateway: gateway,
          store: store,
          authUserIdProvider: () => _userA.uuid,
        );
        addTearDown(service.dispose);

        await service.load();
        final inFlight = service.resetToDefaults();
        await Future<void>.delayed(Duration.zero);

        await service.update(
          const UserPreferencesDraft(simplifiedLayout: true),
        );
        resetCompleter.complete(
          sp.UserPreferencesSaveResult(
            conflict: false,
            preferences: _makeRow(version: 3),
          ),
        );
        await inFlight;

        expect(service.state.value.current.simplifiedLayout, isTrue);
        expect(service.state.value.isDirty, isTrue);
        expect(service.state.value.isSyncing, isFalse);
        expect(service.state.value.baseServerVersion, 3);
      },
    );

    test('handles corrupt cache JSON gracefully without crashing', () async {
      final store = InMemoryKeyValueStore({
        ServerpodPreferencesService.guestCacheKey: jsonEncode('not-a-map'),
      });
      final service = ServerpodPreferencesService(
        gateway: _FakePreferencesGateway(),
        store: store,
        authUserIdProvider: () => null,
      );
      addTearDown(service.dispose);

      await service.load();
      expect(service.state.value.current, const UserPreferencesDraft());
      expect(service.state.value.errorMessage, isNotNull);
    });
  });
}

class _CompletingPreferencesGateway implements UserPreferencesGateway {
  _CompletingPreferencesGateway({
    this.onGet,
    this.onSave,
    this.onReset,
  });

  final Future<sp.UserPreferences> Function()? onGet;
  final Future<sp.UserPreferencesSaveResult> Function(
    sp.UserPreferencesInput input,
    int? expectedVersion,
  )?
  onSave;
  final Future<sp.UserPreferencesSaveResult> Function(int? expectedVersion)?
  onReset;

  @override
  Future<sp.UserPreferences> getMyPreferences() =>
      onGet != null ? onGet!() : Future.value(_makeRow(version: 1));

  @override
  Future<sp.UserPreferencesSaveResult> saveMyPreferences(
    sp.UserPreferencesInput input,
    int? expectedVersion,
  ) => onSave != null
      ? onSave!(input, expectedVersion)
      : Future.value(
          sp.UserPreferencesSaveResult(
            conflict: false,
            preferences: _makeRowFromInput(input, version: 2),
          ),
        );

  @override
  Future<sp.UserPreferencesSaveResult> resetMyPreferences(
    int? expectedVersion,
  ) => onReset != null
      ? onReset!(expectedVersion)
      : Future.value(
          sp.UserPreferencesSaveResult(
            conflict: false,
            preferences: _makeRow(version: 2),
          ),
        );
}
