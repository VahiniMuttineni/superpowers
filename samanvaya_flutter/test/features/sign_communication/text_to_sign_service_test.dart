import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

void main() {
  group('MockTextToSignService (ISL)', () {
    const service = MockTextToSignService();

    test('converts starter ISL words and multi-word phrases', () {
      final result = service.convert('Namaste, thank you! Water please?');

      expect(result.unsupportedWords, isEmpty);
      expect(result.tokens.map((token) => token.gloss).toList(), [
        'NAMASTE',
        'THANK_YOU',
        'WATER',
        'PLEASE',
      ]);
      expect(result.tokens.every((token) => token.isSupported), isTrue);
      expect(
        result.tokens.every(
          (token) =>
              token.assetPath != null &&
              token.assetPath!.startsWith('assets/sign_animations/'),
        ),
        isTrue,
      );
    });

    test('marks unsupported words explicitly without dropping or guessing', () {
      final result = service.convert('Hello appointment tomorrow!');

      expect(result.tokens.length, 3);
      expect(result.tokens[0].gloss, 'NAMASTE');
      expect(result.tokens[0].isSupported, isTrue);

      expect(result.tokens[1].gloss, 'APPOINTMENT');
      expect(result.tokens[1].isSupported, isFalse);
      expect(result.tokens[1].assetPath, isNull);

      expect(result.tokens[2].gloss, 'TOMORROW');
      expect(result.tokens[2].isSupported, isFalse);
      expect(result.tokens[2].assetPath, isNull);

      expect(result.unsupportedWords, ['appointment', 'tomorrow']);
      expect(result.hasUnsupportedWords, isTrue);
    });

    test('returns empty sequence for blank or punctuation-only input', () {
      final emptyResult = service.convert('   ');
      final punctuationResult = service.convert('... !!! ???');

      expect(emptyResult.tokens, isEmpty);
      expect(emptyResult.unsupportedWords, isEmpty);
      expect(punctuationResult.tokens, isEmpty);
      expect(punctuationResult.unsupportedWords, isEmpty);
    });
  });
}
