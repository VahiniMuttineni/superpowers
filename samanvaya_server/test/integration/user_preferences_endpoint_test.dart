import 'dart:convert';

import 'package:samanvaya_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given UserPreferencesEndpoint', (sessionBuilder, endpoints) {
    late UuidValue userAId;
    late UuidValue userBId;
    late TestSessionBuilder userA;
    late TestSessionBuilder userB;
    late TestSessionBuilder unauthed;

    Future<UuidValue> createAuthUser(Session session) async {
      final user = await AuthUser.db.insertRow(
        session,
        AuthUser(scopeNames: const {}),
      );
      return user.id!;
    }

    setUp(() async {
      final session = sessionBuilder.build();
      userAId = await createAuthUser(session);
      userBId = await createAuthUser(session);
      userA = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          userAId.uuid,
          const {},
        ),
      );
      userB = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          userBId.uuid,
          const {},
        ),
      );
      unauthed = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.unauthenticated(),
      );
    });

    test('when unauthenticated then all methods reject access', () async {
      await expectLater(
        endpoints.userPreferences.getMyPreferences(unauthed),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      await expectLater(
        endpoints.userPreferences.saveMyPreferences(
          unauthed,
          UserPreferencesInput(),
          null,
        ),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      await expectLater(
        endpoints.userPreferences.resetMyPreferences(unauthed, null),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
    });

    test(
      'when calling getMyPreferences initially then creates version 1 with defaults',
      () async {
        final prefs = await endpoints.userPreferences.getMyPreferences(userA);

        expect(prefs.id, isNotNull);
        expect(prefs.authUserId, userAId);
        expect(prefs.version, 1);
        expect(prefs.preferredLanguage, 'en');
        expect(prefs.voiceLocale, isNull);
        expect(prefs.textScale, 1.0);
        expect(prefs.highContrast, isFalse);
        expect(prefs.reduceMotion, isFalse);
        expect(prefs.sensoryFriendlyMode, isFalse);
        expect(prefs.simplifiedLayout, isFalse);
        expect(prefs.captionsEnabled, isTrue);
        expect(prefs.audioAlertsEnabled, isTrue);
        expect(prefs.hapticAlertsEnabled, isTrue);
        expect(prefs.visualAlertsEnabled, isTrue);
      },
    );

    test(
      'when saving valid input then increments version and isolates users',
      () async {
        final first = await endpoints.userPreferences.saveMyPreferences(
          userA,
          UserPreferencesInput(
            preferredLanguage: ' en-US ',
            voiceLocale: '   ',
            textScale: 1.5,
            highContrast: true,
            sensoryFriendlyMode: true,
            simplifiedLayout: true,
          ),
          null,
        );
        expect(first.conflict, isFalse);
        expect(first.preferences.version, 1);
        expect(first.preferences.preferredLanguage, 'en-US');
        expect(first.preferences.voiceLocale, isNull);
        expect(first.preferences.authUserId, userAId);

        final second = await endpoints.userPreferences.saveMyPreferences(
          userA,
          UserPreferencesInput(
            preferredLanguage: 'en',
            voiceLocale: 'en-GB',
            textScale: 1.25,
            reduceMotion: true,
          ),
          first.preferences.version,
        );
        expect(second.conflict, isFalse);
        expect(second.preferences.id, first.preferences.id);
        expect(second.preferences.version, 2);
        expect(second.preferences.voiceLocale, 'en-GB');
        expect(second.preferences.reduceMotion, isTrue);

        // User B remains completely isolated with default version 1 row.
        final userBPrefs = await endpoints.userPreferences.getMyPreferences(
          userB,
        );
        expect(userBPrefs.authUserId, userBId);
        expect(userBPrefs.version, 1);
        expect(userBPrefs.reduceMotion, isFalse);
        expect(userBPrefs.textScale, 1.0);
      },
    );

    test(
      'when saving with stale or null expectedVersion then returns conflict without overwriting',
      () async {
        final created = await endpoints.userPreferences.getMyPreferences(userA);
        final updated = await endpoints.userPreferences.saveMyPreferences(
          userA,
          UserPreferencesInput(highContrast: true, textScale: 1.4),
          created.version,
        );
        expect(updated.conflict, isFalse);
        expect(updated.preferences.version, 2);

        final staleResult = await endpoints.userPreferences.saveMyPreferences(
          userA,
          UserPreferencesInput(highContrast: false, textScale: 0.9),
          1,
        );
        expect(staleResult.conflict, isTrue);
        expect(staleResult.preferences.version, 2);
        expect(staleResult.preferences.highContrast, isTrue);
        expect(staleResult.preferences.textScale, 1.4);

        final nullVersionResult = await endpoints.userPreferences
            .saveMyPreferences(
              userA,
              UserPreferencesInput(textScale: 0.8),
              null,
            );
        expect(nullVersionResult.conflict, isTrue);
        expect(nullVersionResult.preferences.version, 2);
        expect(nullVersionResult.preferences.textScale, 1.4);
      },
    );

    test(
      'when calling resetMyPreferences then enforces optimistic concurrency',
      () async {
        await endpoints.userPreferences.saveMyPreferences(
          userA,
          UserPreferencesInput(highContrast: true, textScale: 1.8),
          null,
        );

        final conflict = await endpoints.userPreferences.resetMyPreferences(
          userA,
          99,
        );
        expect(conflict.conflict, isTrue);
        expect(conflict.preferences.highContrast, isTrue);

        final reset = await endpoints.userPreferences.resetMyPreferences(
          userA,
          1,
        );
        expect(reset.conflict, isFalse);
        expect(reset.preferences.version, 2);
        expect(reset.preferences.highContrast, isFalse);
        expect(reset.preferences.textScale, 1.0);
      },
    );

    test('when saving invalid values then throws validation exception', () async {
      await expectLater(
        endpoints.userPreferences.saveMyPreferences(
          userA,
          UserPreferencesInput(preferredLanguage: 'bad_locale'),
          null,
        ),
        throwsA(isA<UserPreferencesValidationException>()),
      );
      await expectLater(
        endpoints.userPreferences.saveMyPreferences(
          userA,
          UserPreferencesInput(voiceLocale: 'x'),
          null,
        ),
        throwsA(isA<UserPreferencesValidationException>()),
      );
      for (final invalidScale in [0.79, 2.01]) {
        await expectLater(
          endpoints.userPreferences.saveMyPreferences(
            userA,
            UserPreferencesInput(textScale: invalidScale),
            null,
          ),
          throwsA(isA<UserPreferencesValidationException>()),
        );
      }
      // Non-finite doubles are rejected at the JSON protocol serialization layer.
      for (final nonFinite in [double.nan, double.infinity]) {
        await expectLater(
          endpoints.userPreferences.saveMyPreferences(
            userA,
            UserPreferencesInput(textScale: nonFinite),
            null,
          ),
          throwsA(isA<JsonUnsupportedObjectError>()),
        );
      }
    });
  });

  withServerpod(
    'Given concurrent UserPreferencesEndpoint requests',
    (sessionBuilder, endpoints) {
      Future<UuidValue> createAuthUser(Session session) async {
        return (await AuthUser.db.insertRow(session, AuthUser(scopeNames: const {}))).id!;
      }

      test(
        'when initializing defaults concurrently then creates exactly one row',
        () async {
          final session = sessionBuilder.build();
          final userId = await createAuthUser(session);
          final authed = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              userId.uuid,
              const {},
            ),
          );

          final results = await Future.wait([
            endpoints.userPreferences.getMyPreferences(authed),
            endpoints.userPreferences.getMyPreferences(authed),
            endpoints.userPreferences.getMyPreferences(authed),
          ]);

          final ids = results.map((p) => p.id).toSet();
          expect(ids, hasLength(1));
          expect(results.every((p) => p.version == 1), isTrue);
        },
      );

      test(
        'when saving concurrently with same version then exactly one succeeds',
        () async {
          final session = sessionBuilder.build();
          final userId = await createAuthUser(session);
          final authed = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              userId.uuid,
              const {},
            ),
          );

          await endpoints.userPreferences.getMyPreferences(authed);

          final results = await Future.wait([
            endpoints.userPreferences.saveMyPreferences(
              authed,
              UserPreferencesInput(textScale: 1.2),
              1,
            ),
            endpoints.userPreferences.saveMyPreferences(
              authed,
              UserPreferencesInput(textScale: 1.8),
              1,
            ),
          ]);

          final successes = results.where((r) => !r.conflict).toList();
          final conflicts = results.where((r) => r.conflict).toList();
          expect(successes, hasLength(1));
          expect(conflicts, hasLength(1));
          expect(successes.single.preferences.version, 2);
          expect(conflicts.single.preferences.version, 2);
        },
      );

      test(
        'when creating concurrently with null expectedVersion then exactly one succeeds',
        () async {
          final session = sessionBuilder.build();
          final userId = await createAuthUser(session);
          final authed = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              userId.uuid,
              const {},
            ),
          );

          final results = await Future.wait([
            endpoints.userPreferences.saveMyPreferences(
              authed,
              UserPreferencesInput(highContrast: true),
              null,
            ),
            endpoints.userPreferences.saveMyPreferences(
              authed,
              UserPreferencesInput(sensoryFriendlyMode: true),
              null,
            ),
          ]);

          final successes = results.where((r) => !r.conflict).toList();
          final conflicts = results.where((r) => r.conflict).toList();
          expect(successes, hasLength(1));
          expect(conflicts, hasLength(1));
          expect(successes.single.preferences.version, 1);
          expect(conflicts.single.preferences.version, 1);
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
