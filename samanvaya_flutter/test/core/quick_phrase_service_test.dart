import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/mock_quick_phrase_service.dart';
import 'package:samanvaya/core/services/quick_phrase_service.dart';

void main() {
  group('MockQuickPhraseService', () {
    late MockQuickPhraseService service;

    setUp(() {
      service = MockQuickPhraseService();
    });

    tearDown(() {
      service.dispose();
    });

    test(
      'loads starter English phrases ordered by favorite, sortOrder, id',
      () async {
        await service.load();
        final list = service.phrases.value;

        expect(list, isNotEmpty);
        expect(list.first.isFavorite, isTrue);
        expect(list.first.label, 'Need Help');
      },
    );

    test('supports filtering by category', () async {
      await service.load(category: 'NEEDS');
      final list = service.phrases.value;

      expect(list, isNotEmpty);
      expect(list.every((item) => item.category == 'needs'), isTrue);
    });

    test('supports create, update, and delete operations', () async {
      final created = await service.add(
        const QuickPhraseDraft(
          label: ' Call Family ',
          phraseText: ' Please call my family. ',
          category: ' Urgent ',
          sortOrder: 0,
          isFavorite: true,
        ),
      );
      expect(created.label, 'Call Family');
      expect(created.phraseText, 'Please call my family.');
      expect(created.category, 'urgent');

      final updated = await service.update(
        created.id,
        const QuickPhraseDraft(
          label: 'Call Home',
          phraseText: 'Please help me call home.',
          category: 'urgent',
          sortOrder: 2,
          isFavorite: false,
        ),
      );
      expect(updated.label, 'Call Home');
      expect(updated.isFavorite, isFalse);

      await service.remove(created.id);
      expect(
        service.phrases.value.any((item) => item.id == created.id),
        isFalse,
      );
    });

    test('validates fields and rejects invalid drafts', () async {
      await expectLater(
        () => service.add(
          const QuickPhraseDraft(label: '  ', phraseText: 'Valid text'),
        ),
        throwsA(isA<QuickPhraseValidationException>()),
      );
      await expectLater(
        () => service.add(
          QuickPhraseDraft(
            label: 'A' * 61,
            phraseText: 'Valid text',
          ),
        ),
        throwsA(isA<QuickPhraseValidationException>()),
      );
      await expectLater(
        () => service.add(
          const QuickPhraseDraft(label: 'Ok', phraseText: ''),
        ),
        throwsA(isA<QuickPhraseValidationException>()),
      );
      await expectLater(
        () => service.add(
          const QuickPhraseDraft(
            label: 'Ok',
            phraseText: 'Hello',
            category: 'bad category!',
          ),
        ),
        throwsA(isA<QuickPhraseValidationException>()),
      );
      await expectLater(
        () => service.add(
          const QuickPhraseDraft(
            label: 'Ok',
            phraseText: 'Hello',
            locale: 'bad_locale',
          ),
        ),
        throwsA(isA<QuickPhraseValidationException>()),
      );
      await expectLater(
        () => service.add(
          const QuickPhraseDraft(
            label: 'Ok',
            phraseText: 'Hello',
            sortOrder: -1,
          ),
        ),
        throwsA(isA<QuickPhraseValidationException>()),
      );
    });

    test('throws not-found on missing update or delete id', () async {
      await expectLater(
        () => service.update(
          9999,
          const QuickPhraseDraft(label: 'Hi', phraseText: 'Hello'),
        ),
        throwsA(isA<QuickPhraseNotFoundException>()),
      );
      await expectLater(
        () => service.remove(9999),
        throwsA(isA<QuickPhraseNotFoundException>()),
      );
    });

    test('enforces maximum of 100 phrases per user', () async {
      final fullSeed = List<QuickPhraseItem>.generate(
        QuickPhraseValidation.maxPhrasesPerUser,
        (i) => QuickPhraseItem(
          id: i + 1,
          label: 'Item ${i + 1}',
          phraseText: 'Phrase ${i + 1}',
          sortOrder: i,
        ),
      );
      final cappedService = MockQuickPhraseService(seedPhrases: fullSeed);
      addTearDown(cappedService.dispose);

      await expectLater(
        () => cappedService.add(
          const QuickPhraseDraft(label: 'Overflow', phraseText: 'Too many'),
        ),
        throwsA(isA<QuickPhraseLimitException>()),
      );
    });
  });
}
