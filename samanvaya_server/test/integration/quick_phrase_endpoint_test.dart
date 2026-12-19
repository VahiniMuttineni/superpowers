import 'package:samanvaya_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod('Given QuickPhraseEndpoint', (sessionBuilder, endpoints) {
    late UuidValue userAId;
    late UuidValue userBId;
    late TestSessionBuilder userA;
    late TestSessionBuilder userB;
    late TestSessionBuilder unauthed;

    setUp(() async {
      final session = sessionBuilder.build();
      userAId = (await AuthUser.db.insertRow(session, AuthUser(scopeNames: const {}))).id!;
      userBId = (await AuthUser.db.insertRow(session, AuthUser(scopeNames: const {}))).id!;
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
        endpoints.quickPhrase.listMyPhrases(unauthed),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      await expectLater(
        endpoints.quickPhrase.createPhrase(
          unauthed,
          QuickPhraseInput(label: 'Help', phraseText: 'Please help me'),
        ),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      await expectLater(
        endpoints.quickPhrase.updatePhrase(
          unauthed,
          1,
          QuickPhraseInput(label: 'Help', phraseText: 'Please help me'),
        ),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      await expectLater(
        endpoints.quickPhrase.deletePhrase(unauthed, 1),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
    });

    test(
      'when managing phrases then supports CRUD, normalization, category filter, and canonical ordering',
      () async {
        final normalFirst = await endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(
            label: ' Water ',
            phraseText: ' Could I have water? ',
            category: ' NEEDS ',
            sortOrder: 1,
          ),
        );
        expect(normalFirst.label, 'Water');
        expect(normalFirst.phraseText, 'Could I have water?');
        expect(normalFirst.category, 'needs');
        expect(normalFirst.authUserId, userAId);

        final favLaterOrder = await endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(
            label: 'Urgent',
            phraseText: 'I need urgent help.',
            category: 'urgent',
            sortOrder: 5,
            isFavorite: true,
          ),
        );
        final favEarlierOrder = await endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(
            label: 'Help',
            phraseText: 'Excuse me, please help.',
            category: 'needs',
            sortOrder: 2,
            isFavorite: true,
          ),
        );
        final normalZero = await endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(
            label: 'Thanks',
            phraseText: 'Thank you.',
            category: 'greetings',
            sortOrder: 0,
          ),
        );

        final ordered = await endpoints.quickPhrase.listMyPhrases(userA);
        expect(
          ordered.map((p) => p.id).toList(),
          [
            favEarlierOrder.id,
            favLaterOrder.id,
            normalZero.id,
            normalFirst.id,
          ],
        );

        final filtered = await endpoints.quickPhrase.listMyPhrases(
          userA,
          category: ' NEEDS ',
        );
        expect(
          filtered.map((p) => p.id).toList(),
          [favEarlierOrder.id, normalFirst.id],
        );

        final updated = await endpoints.quickPhrase.updatePhrase(
          userA,
          normalFirst.id!,
          QuickPhraseInput(
            label: 'Warm Water',
            phraseText: 'Warm water please.',
            category: 'needs',
            sortOrder: 0,
            isFavorite: true,
          ),
        );
        expect(updated.label, 'Warm Water');
        expect(updated.isFavorite, isTrue);

        await endpoints.quickPhrase.deletePhrase(userA, normalZero.id!);
        final remaining = await endpoints.quickPhrase.listMyPhrases(userA);
        expect(remaining.any((p) => p.id == normalZero.id), isFalse);
      },
    );

    test(
      'when accessing another user phrase then isolates list, update, and delete',
      () async {
        final createdA = await endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(label: 'Private A', phraseText: 'User A phrase'),
        );

        final userBList = await endpoints.quickPhrase.listMyPhrases(userB);
        expect(userBList, isEmpty);

        await expectLater(
          endpoints.quickPhrase.updatePhrase(
            userB,
            createdA.id!,
            QuickPhraseInput(label: 'Hijack', phraseText: 'Nope'),
          ),
          throwsA(isA<QuickPhraseApiNotFoundException>()),
        );
        await expectLater(
          endpoints.quickPhrase.deletePhrase(userB, createdA.id!),
          throwsA(isA<QuickPhraseApiNotFoundException>()),
        );

        final stillThere = await endpoints.quickPhrase.listMyPhrases(userA);
        expect(stillThere, hasLength(1));
        expect(stillThere.single.label, 'Private A');
      },
    );

    test('when input is invalid then throws validation exception', () async {
      await expectLater(
        endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(label: '   ', phraseText: 'Valid'),
        ),
        throwsA(isA<QuickPhraseApiValidationException>()),
      );
      await expectLater(
        endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(label: 'A' * 61, phraseText: 'Valid'),
        ),
        throwsA(isA<QuickPhraseApiValidationException>()),
      );
      await expectLater(
        endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(label: 'Ok', phraseText: ''),
        ),
        throwsA(isA<QuickPhraseApiValidationException>()),
      );
      await expectLater(
        endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(label: 'Ok', phraseText: 'B' * 301),
        ),
        throwsA(isA<QuickPhraseApiValidationException>()),
      );
      await expectLater(
        endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(
            label: 'Ok',
            phraseText: 'Hi',
            category: 'bad category!',
          ),
        ),
        throwsA(isA<QuickPhraseApiValidationException>()),
      );
      await expectLater(
        endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(
            label: 'Ok',
            phraseText: 'Hi',
            locale: 'bad_locale',
          ),
        ),
        throwsA(isA<QuickPhraseApiValidationException>()),
      );
      await expectLater(
        endpoints.quickPhrase.createPhrase(
          userA,
          QuickPhraseInput(label: 'Ok', phraseText: 'Hi', sortOrder: -1),
        ),
        throwsA(isA<QuickPhraseApiValidationException>()),
      );
    });
  });

  withServerpod(
    'Given concurrent QuickPhraseEndpoint limit checks',
    (sessionBuilder, endpoints) {
      test(
        'when creating two phrases concurrently at 99 saved phrases then only one succeeds',
        () async {
          final session = sessionBuilder.build();
          final userId = (await AuthUser.db.insertRow(
            session,
            AuthUser(scopeNames: const {}),
          )).id!;
          final authed = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              userId.uuid,
              const {},
            ),
          );

          final seed = List<QuickPhrase>.generate(
            99,
            (i) => QuickPhrase(
              authUserId: userId,
              label: 'Phrase ${i + 1}',
              phraseText: 'Saved phrase ${i + 1}',
              sortOrder: i,
            ),
          );
          await QuickPhrase.db.insert(session, seed);

          Future<bool> attemptCreate(String label) async {
            try {
              await endpoints.quickPhrase.createPhrase(
                authed,
                QuickPhraseInput(label: label, phraseText: 'Race payload'),
              );
              return true;
            } on QuickPhraseApiLimitException {
              return false;
            }
          }

          final outcomes = await Future.wait([
            attemptCreate('Race 1'),
            attemptCreate('Race 2'),
          ]);

          expect(outcomes.where((ok) => ok), hasLength(1));
          expect(outcomes.where((ok) => !ok), hasLength(1));

          final total = await endpoints.quickPhrase.listMyPhrases(authed);
          expect(total, hasLength(100));
        },
      );
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
