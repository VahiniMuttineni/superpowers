import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

class _SyntheticVerifiedManifestBundle extends CachingAssetBundle {
  static const String _clipJson =
      '{"gloss":"TEST","category":"word","durationMs":900,"stages":[[{"bone":"mixamorigLeftArm","property":"rotation","axis":"x","targetRadians":-0.4,"direction":"-"}]]}';

  @override
  Future<ByteData> load(String key) async {
    throw FlutterError('Unexpected binary asset load: $key');
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    switch (key) {
      case 'assets/sign_animations/isl_vocabulary_manifest.json':
        return jsonEncode({
          'signLanguage': 'ISL',
          'assetsIncluded': true,
          'defaultPose': {
            'id': 'DEFAULT_POSE',
            'assetPath': 'assets/sign_animations/default_pose.json',
          },
          'words': [
            {
              'gloss': 'HOME',
              'assetPath': 'assets/sign_animations/words/HOME.json',
              'durationMs': 1600,
              'triggers': ['home'],
              'signerValidated': true,
            },
            {
              'gloss': 'MISSING_CLIP',
              'assetPath': 'assets/sign_animations/words/DOES_NOT_EXIST.json',
              'durationMs': 1200,
              'triggers': ['missing'],
            },
          ],
          'alphabets': [
            {
              'letter': 'A',
              'assetPath': 'assets/sign_animations/alphabets/A.json',
              'durationMs': 900,
            },
          ],
        });
      case 'assets/sign_animations/default_pose.json':
      case 'assets/sign_animations/words/HOME.json':
      case 'assets/sign_animations/alphabets/A.json':
        return _clipJson;
      default:
        throw FlutterError('Missing asset: $key');
    }
  }
}

class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    throw FlutterError('Missing asset: $key');
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    throw FlutterError('Missing asset: $key');
  }
}

BundledTextToSignService _buildTestBundledService() {
  return BundledTextToSignService(
    wordEntries: const [
      BundledIslWordEntry(
        gloss: 'HOME',
        assetPath: 'assets/sign_animations/words/HOME.json',
        durationMs: 1600,
        triggers: ['home'],
        isSignerValidated: true,
      ),
      BundledIslWordEntry(
        gloss: 'PERSON',
        assetPath: 'assets/sign_animations/words/PERSON.json',
        durationMs: 1600,
        triggers: ['person'],
        isSignerValidated: true,
      ),
      BundledIslWordEntry(
        gloss: 'TIME',
        assetPath: 'assets/sign_animations/words/TIME.json',
        durationMs: 1900,
        triggers: ['time'],
        isSignerValidated: true,
      ),
      BundledIslWordEntry(
        gloss: 'YOU',
        assetPath: 'assets/sign_animations/words/YOU.json',
        durationMs: 1200,
        triggers: ['you'],
        isSignerValidated: true,
      ),
    ],
    alphabetEntries: [
      for (var code = 65; code <= 90; code++)
        BundledIslAlphabetEntry(
          letter: String.fromCharCode(code),
          assetPath:
              'assets/sign_animations/alphabets/${String.fromCharCode(code)}.json',
          durationMs: 900,
        ),
    ],
  );
}

void main() {
  group('BundledTextToSignService (ISL Vocabulary & Asset Availability)', () {
    final service = _buildTestBundledService();

    test('exposes verified catalog entries when clip pack is available', () {
      expect(service.isAnimationPackAvailable, isTrue);
      expect(service.supportedVocabulary, ['HOME', 'PERSON', 'TIME', 'YOU']);
      expect(service.supportedAlphabets.length, 26);
      expect(service.supportedAlphabets.first, 'A');
      expect(service.supportedAlphabets.last, 'Z');
    });

    test(
      'handles mixed-case input case-insensitively and preserves sourceText',
      () {
        const original = 'HoMe TiMe YoU pErSoN';
        final result = service.convert(original);

        expect(result.sourceText, original);
        expect(result.unsupportedWords, isEmpty);
        expect(result.hasUnsupportedWords, isFalse);
        expect(result.tokens.map((t) => t.gloss).toList(), [
          'HOME',
          'TIME',
          'YOU',
          'PERSON',
        ]);
        expect(result.tokens.map((t) => t.assetPath).toList(), [
          'assets/sign_animations/words/HOME.json',
          'assets/sign_animations/words/TIME.json',
          'assets/sign_animations/words/YOU.json',
          'assets/sign_animations/words/PERSON.json',
        ]);
        expect(result.tokens.every((t) => t.isSupported), isTrue);
      },
    );

    test('normalizes punctuation and excess whitespace across words', () {
      const original =
          '  \t "Home," \n time!  (You?) — Person...  home/time;  \'you\'  ';
      final result = service.convert(original);

      expect(result.sourceText, original);
      expect(result.unsupportedWords, isEmpty);
      expect(result.tokens.map((t) => t.gloss).toList(), [
        'HOME',
        'TIME',
        'YOU',
        'PERSON',
        'HOME',
        'TIME',
        'YOU',
      ]);
    });

    test(
      'returns empty sequences for empty, whitespace, and punctuation-only input',
      () {
        for (final input in ['', '   \t\n  ', '... !!! ??? — () ""']) {
          final result = service.convert(input);
          expect(result.sourceText, input);
          expect(result.tokens, isEmpty);
          expect(result.unsupportedWords, isEmpty);
          expect(result.hasUnsupportedWords, isFalse);
        }
      },
    );

    test(
      'reports unsupported words, contractions, digits, and single letters honestly',
      () {
        const original = 'I see a happy person at home, you\'re 2026!';
        final result = service.convert(original);

        expect(result.sourceText, original);
        expect(result.hasUnsupportedWords, isTrue);
        expect(result.unsupportedWords, [
          'i',
          'see',
          'a',
          'happy',
          'at',
          "you're",
          '2026',
        ]);

        final supportedTokens = result.tokens
            .where((t) => t.isSupported)
            .toList();
        expect(supportedTokens.map((t) => t.gloss).toList(), [
          'PERSON',
          'HOME',
        ]);

        final unsupportedTokens = result.tokens
            .where((t) => !t.isSupported)
            .toList();
        expect(unsupportedTokens.map((t) => t.gloss).toList(), [
          'I',
          'SEE',
          'A',
          'HAPPY',
          'AT',
          "YOU'RE",
          '2026',
        ]);
        expect(unsupportedTokens.every((t) => t.assetPath == null), isTrue);
      },
    );

    test(
      'treats non-English locales as unsupported without fabricating signs',
      () {
        final enInResult = service.convert('home you', locale: 'en-IN');
        expect(enInResult.unsupportedWords, isEmpty);
        expect(enInResult.tokens.map((t) => t.gloss).toList(), ['HOME', 'YOU']);

        final hiResult = service.convert('home you', locale: 'hi-IN');
        expect(hiResult.unsupportedWords, ['home', 'you']);
        expect(hiResult.tokens.every((t) => !t.isSupported), isTrue);
      },
    );

    test(
      'builds explicit A-Z fingerspelling fallback without claiming word translation',
      () {
        final fallback = service.buildFingerspellingFallback('Asha-9');

        expect(fallback.isWordTranslation, isFalse);
        expect(fallback.originalWord, 'Asha-9');
        expect(fallback.tokens.length, 6);
        expect(fallback.tokens.take(4).map((t) => t.gloss).toList(), [
          'A',
          'S',
          'H',
          'A',
        ]);
        expect(
          fallback.tokens
              .take(4)
              .every(
                (t) =>
                    t.isSupported &&
                    t.assetPath ==
                        'assets/sign_animations/alphabets/${t.gloss}.json',
              ),
          isTrue,
        );
        expect(fallback.hasUnsupportedCharacters, isTrue);
        expect(fallback.unsupportedCharacters, ['-', '9']);
        expect(fallback.tokens[4].isSupported, isFalse);
        expect(fallback.tokens[5].isSupported, isFalse);
      },
    );

    test(
      'defaults safely to unavailable and parses committed excluded manifest honestly',
      () async {
        final defaultService = BundledTextToSignService();
        expect(defaultService.isAnimationPackAvailable, isFalse);
        expect(defaultService.supportedVocabulary, isEmpty);
        final fallbackResult = defaultService.convert('Home time');
        expect(fallbackResult.unsupportedWords, ['home', 'time']);
        expect(fallbackResult.tokens.every((t) => !t.isSupported), isTrue);
        expect(fallbackResult.tokens.every((t) => t.assetPath == null), isTrue);

        final emptyLoaded = await BundledTextToSignService.loadFromAssetBundle(
          _EmptyBundle(),
        );
        expect(emptyLoaded.isAnimationPackAvailable, isFalse);
        expect(emptyLoaded.supportedVocabulary, isEmpty);

        File resolveCommitted(String relativePath) {
          final direct = File(relativePath);
          if (direct.existsSync()) {
            return direct;
          }
          return File('samanvaya_flutter/$relativePath');
        }

        final manifestFile = resolveCommitted(
          'assets/sign_animations/isl_vocabulary_manifest.json',
        );
        final manifestJson = manifestFile.readAsStringSync();
        final fromManifest = BundledTextToSignService.fromManifestJson(
          manifestJson,
        );
        expect(fromManifest.isAnimationPackAvailable, isFalse);
        expect(fromManifest.supportedVocabulary, isEmpty);
        expect(fromManifest.supportedAlphabets, isEmpty);
        expect(fromManifest.availabilityMessage, isNotEmpty);
      },
    );

    test(
      'loadFromAssetBundle enables only entries whose clip JSONs actually load',
      () async {
        final loaded = await BundledTextToSignService.loadFromAssetBundle(
          _SyntheticVerifiedManifestBundle(),
        );
        expect(loaded.isAnimationPackAvailable, isTrue);
        expect(loaded.supportedVocabulary, ['HOME']);
        expect(loaded.supportedAlphabets, ['A']);

        final res = loaded.convert('Home missing');
        expect(res.tokens.first.isSupported, isTrue);
        expect(res.tokens.last.isSupported, isFalse);
        expect(res.tokens.last.assetPath, isNull);
      },
    );
  });
}
