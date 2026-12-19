import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/accessibility_profile_service.dart';
import 'package:samanvaya/core/services/local_key_value_store.dart';
import 'package:samanvaya/core/services/serverpod_accessibility_profile_service.dart';
import 'package:samanvaya_client/samanvaya_client.dart' as sp;
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

final _userA = sp.UuidValue.fromString('00000000-0000-4000-8000-000000000001');
final _userB = sp.UuidValue.fromString('00000000-0000-4000-8000-000000000002');

void main() {
  group('ServerpodAccessibilityProfileService', () {
    test('returns guest profile when unauthenticated', () async {
      var called = false;
      final service = ServerpodAccessibilityProfileService(
        fetchProfile: () async {
          called = true;
          throw UnimplementedError();
        },
        authUserIdProvider: () => null,
      );
      addTearDown(service.dispose);

      expect(await service.getProfile(), UserDisplayProfile.guest);
      expect(await service.canEditProfile(), isFalse);
      expect(called, isFalse);
    });

    test(
      'maps authenticated UserProfileModel and keeps editing disabled',
      () async {
        final store = InMemoryKeyValueStore();
        final service = ServerpodAccessibilityProfileService(
          fetchProfile: () async => UserProfileModel(
            authUserId: _userA,
            fullName: 'Asha Rao',
            userName: 'asha',
            email: 'asha@example.com',
            imageUrl: Uri.parse('https://example.com/asha.png'),
          ),
          authUserIdProvider: () => _userA.uuid,
          store: store,
        );
        addTearDown(service.dispose);

        final profile = await service.getProfile();
        expect(profile.isGuest, isFalse);
        expect(profile.displayName, 'Asha Rao');
        expect(profile.email, 'asha@example.com');
        expect(profile.avatarUrl, 'https://example.com/asha.png');
        expect(await service.canEditProfile(), isFalse);
        expect(
          store.entries.containsKey(
            ServerpodAccessibilityProfileService.cacheKeyForUser(_userA.uuid),
          ),
          isTrue,
        );
      },
    );

    test(
      'falls back through userName, email, and default display name',
      () {
        expect(
          ServerpodAccessibilityProfileService.profileFromModel(
            UserProfileModel(authUserId: _userA, userName: 'asha'),
          ).displayName,
          'asha',
        );
        expect(
          ServerpodAccessibilityProfileService.profileFromModel(
            UserProfileModel(authUserId: _userA, email: 'asha@example.com'),
          ).displayName,
          'asha@example.com',
        );
        expect(
          ServerpodAccessibilityProfileService.profileFromModel(
            UserProfileModel(authUserId: _userA),
          ).displayName,
          'Samanvaya User',
        );
      },
    );

    test(
      'rethrows fetch error with no cache, uses own cached profile after prior '
      'fetch, and isolates across users',
      () async {
        final authUserNotifier = ValueNotifier<String?>(_userA.uuid);
        addTearDown(authUserNotifier.dispose);
        final store = InMemoryKeyValueStore();
        var shouldFail = true;

        final service = ServerpodAccessibilityProfileService(
          fetchProfile: () async {
            if (shouldFail) {
              throw Exception('offline');
            }
            return UserProfileModel(
              authUserId: _userA,
              fullName: 'Asha Rao',
              email: 'asha@example.com',
            );
          },
          authUserIdProvider: () => authUserNotifier.value,
          store: store,
          authChanges: authUserNotifier,
        );
        addTearDown(service.dispose);

        // No cache yet: must rethrow instead of returning mock or guest.
        await expectLater(service.getProfile, throwsException);

        // First fetch succeeds and caches for User A.
        shouldFail = false;
        expect((await service.getProfile()).displayName, 'Asha Rao');

        // Offline retry for same user returns cached display metadata.
        shouldFail = true;
        expect((await service.getProfile()).displayName, 'Asha Rao');

        // Switch to User B with no cache: must NOT leak User A's profile.
        authUserNotifier.value = _userB.uuid;
        await expectLater(service.getProfile, throwsException);
      },
    );

    test(
      'ignores stale in-flight profile response or error after auth switch '
      '(including A -> B -> A)',
      () async {
        final authUserNotifier = ValueNotifier<String?>(_userA.uuid);
        addTearDown(authUserNotifier.dispose);
        final store = InMemoryKeyValueStore();
        final staleCompleter = Completer<UserProfileModel>();
        final staleErrorCompleter = Completer<UserProfileModel>();
        var calls = 0;

        final service = ServerpodAccessibilityProfileService(
          fetchProfile: () {
            calls++;
            if (calls == 1) return staleCompleter.future;
            if (calls == 2) return staleErrorCompleter.future;
            return Future.value(
              UserProfileModel(
                authUserId: sp.UuidValue.fromString(authUserNotifier.value!),
                fullName: authUserNotifier.value == _userB.uuid
                    ? 'Bala Rao'
                    : 'Current Asha',
              ),
            );
          },
          authUserIdProvider: () => authUserNotifier.value,
          store: store,
          authChanges: authUserNotifier,
        );
        addTearDown(service.dispose);

        final staleSuccess = service.getProfile();
        final staleFailure = service.getProfile();

        // Switch A -> B -> A while both stale calls are pending.
        authUserNotifier.value = _userB.uuid;
        expect((await service.getProfile()).displayName, 'Bala Rao');

        authUserNotifier.value = _userA.uuid;
        expect((await service.getProfile()).displayName, 'Current Asha');

        staleCompleter.complete(
          UserProfileModel(authUserId: _userA, fullName: 'Stale Asha'),
        );
        staleErrorCompleter.completeError(Exception('stale offline error'));
        await staleSuccess;
        await expectLater(staleFailure, throwsException);

        // Cache for User A must remain 'Current Asha', never 'Stale Asha'.
        final cachedA =
            store.entries[ServerpodAccessibilityProfileService.cacheKeyForUser(
              _userA.uuid,
            )]!;
        expect(cachedA, contains('Current Asha'));
        expect(cachedA, isNot(contains('Stale Asha')));
      },
    );
  });
}
