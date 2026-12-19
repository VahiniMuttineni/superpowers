import 'package:samanvaya_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart' show Scope, UuidValue;
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/anonymous.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Given AnonymousIdpEndpoint',
    (sessionBuilder, endpoints) {
      final createdUserIds = <UuidValue>[];

      Future<void> cleanupRateLimitRows() async {
        final session = sessionBuilder.build();
        await session.db.unsafeExecute(
          "DELETE FROM \"serverpod_auth_idp_rate_limited_request_attempt\" WHERE \"domain\" = 'anonymous'",
        );
      }

      setUpAll(() {
        AuthServices.set(
          tokenManagerBuilders: [
            JwtConfigFromPasswords(),
          ],
          identityProviderBuilders: const [
            AnonymousIdpConfig(
              perIpAddressRateLimit: RateLimit(
                maxAttempts: 20,
                timeframe: Duration(hours: 1),
              ),
            ),
          ],
        );
      });

      setUp(() async {
        createdUserIds.clear();
        await cleanupRateLimitRows();
      });

      tearDown(() async {
        final session = sessionBuilder.build();
        for (final id in createdUserIds) {
          await AuthUser.db.deleteWhere(
            session,
            where: (t) => t.id.equals(id),
          );
        }
        await cleanupRateLimitRows();
      });

      test(
        'when two anonymous users log in then they receive distinct sessions and isolated preferences and phrases',
        () async {
          final authA = await endpoints.anonymousIdp.login(sessionBuilder);
          final authB = await endpoints.anonymousIdp.login(sessionBuilder);
          createdUserIds.addAll([authA.authUserId, authB.authUserId]);

          expect(authA.token, isNotEmpty);
          expect(authB.token, isNotEmpty);
          expect(authA.authUserId, isNot(equals(authB.authUserId)));

          final userA = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              authA.authUserId.uuid,
              authA.scopeNames.map(Scope.new).toSet(),
            ),
          );
          final userB = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              authB.authUserId.uuid,
              authB.scopeNames.map(Scope.new).toSet(),
            ),
          );

          // Preferences isolation & persistence
          final prefsA0 = await endpoints.userPreferences.getMyPreferences(
            userA,
          );
          final prefsB0 = await endpoints.userPreferences.getMyPreferences(
            userB,
          );
          expect(prefsA0.highContrast, isFalse);
          expect(prefsB0.highContrast, isFalse);

          final savedA = await endpoints.userPreferences.saveMyPreferences(
            userA,
            UserPreferencesInput(
              preferredLanguage: 'en',
              voiceLocale: 'en-IN',
              highContrast: true,
              textScale: 1.4,
              reduceMotion: true,
              sensoryFriendlyMode: true,
              simplifiedLayout: false,
              audioAlertsEnabled: true,
              visualAlertsEnabled: true,
              hapticAlertsEnabled: true,
            ),
            prefsA0.version,
          );
          expect(savedA.preferences.highContrast, isTrue);

          final prefsB1 = await endpoints.userPreferences.getMyPreferences(
            userB,
          );
          expect(prefsB1.highContrast, isFalse);
          expect(prefsB1.textScale, equals(prefsB0.textScale));

          // Quick phrase CRUD & cross-user isolation
          final createdA = await endpoints.quickPhrase.createPhrase(
            userA,
            QuickPhraseInput(
              label: 'Need water',
              phraseText: 'Could I have some water please?',
              category: 'needs',
              isFavorite: true,
            ),
          );
          final listA = await endpoints.quickPhrase.listMyPhrases(userA);
          final listB = await endpoints.quickPhrase.listMyPhrases(userB);
          expect(listA.map((p) => p.id), contains(createdA.id));
          expect(listB, isEmpty);

          // User B cannot modify or delete User A's phrase
          await expectLater(
            endpoints.quickPhrase.updatePhrase(
              userB,
              createdA.id!,
              QuickPhraseInput(
                label: 'Hijacked',
                phraseText: 'Should fail',
                category: 'needs',
              ),
            ),
            throwsA(isA<QuickPhraseApiNotFoundException>()),
          );
          await expectLater(
            endpoints.quickPhrase.deletePhrase(userB, createdA.id!),
            throwsA(isA<QuickPhraseApiNotFoundException>()),
          );

          // User A can edit and delete their own phrase
          final editedA = await endpoints.quickPhrase.updatePhrase(
            userA,
            createdA.id!,
            QuickPhraseInput(
              label: 'Water please',
              phraseText: 'May I have a glass of water?',
              category: 'needs',
              isFavorite: true,
            ),
          );
          expect(editedA.label, equals('Water please'));
          await endpoints.quickPhrase.deletePhrase(userA, createdA.id!);
          expect(await endpoints.quickPhrase.listMyPhrases(userA), isEmpty);
        },
      );

      test(
        'when unauthenticated then protected routing and geocoding endpoints remain rejected',
        () async {
          final unauthed = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.unauthenticated(),
          );
          await expectLater(
            endpoints.geocoding.searchPlaces(
              unauthed,
              GeocodingSearchRequest(query: 'Charminar'),
            ),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
          await expectLater(
            endpoints.routing.computeRoute(
              unauthed,
              RouteRequest(
                origin: RoutePoint(latitude: 17.3616, longitude: 78.4747),
                destination: RoutePoint(latitude: 17.3850, longitude: 78.4867),
                profile: RoutingProfile.walking,
              ),
            ),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
        },
      );

      test(
        'when anonymous account creation exceeds per-IP rate limit then throws tooManyAttempts',
        () async {
          // Configured AnonymousIdpConfig allows 20 accounts/hour per IP.
          for (var i = 0; i < 20; i++) {
            final auth = await endpoints.anonymousIdp.login(sessionBuilder);
            createdUserIds.add(auth.authUserId);
            expect(auth.authUserId, isNotNull);
          }

          await expectLater(
            endpoints.anonymousIdp.login(sessionBuilder),
            throwsA(
              isA<AnonymousAccountBlockedException>().having(
                (e) => e.reason,
                'reason',
                equals(AnonymousAccountBlockedExceptionReason.tooManyAttempts),
              ),
            ),
          );
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
