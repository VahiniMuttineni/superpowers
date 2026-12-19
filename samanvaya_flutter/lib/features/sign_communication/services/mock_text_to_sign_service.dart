import '../models/sign_token.dart';
import 'isl_vocabulary.dart';
import 'text_to_sign_service.dart';

/// Deterministic offline mock implementation of [TextToSignService] using a
/// starter Indian Sign Language (ISL) dictionary.
class MockTextToSignService implements TextToSignService {
  const MockTextToSignService();

  static final RegExp _edgePunctuation = RegExp(
    r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$',
    unicode: true,
  );
  static final RegExp _whitespace = RegExp(r'\s+');

  @override
  List<String> get supportedVocabulary => IslVocabulary.glosses;

  @override
  SignSequenceResult convert(String text, {String? locale}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return SignSequenceResult(
        sourceText: text,
        tokens: const [],
        unsupportedWords: const [],
      );
    }

    final rawParts = trimmed.split(_whitespace);
    final normalizedWords = <String>[];
    for (final part in rawParts) {
      final cleaned = part.replaceAll(_edgePunctuation, '').toLowerCase();
      if (cleaned.isNotEmpty) {
        normalizedWords.add(cleaned);
      }
    }

    if (normalizedWords.isEmpty) {
      return SignSequenceResult(
        sourceText: text,
        tokens: const [],
        unsupportedWords: const [],
      );
    }

    final tokens = <SignToken>[];
    final unsupportedWords = <String>[];

    var index = 0;
    while (index < normalizedWords.length) {
      // Check two-word ISL phrases (e.g., "thank you") before single words.
      if (index + 1 < normalizedWords.length) {
        final bigram =
            '${normalizedWords[index]} ${normalizedWords[index + 1]}';
        final bigramEntry = IslVocabulary.byTrigger[bigram];
        if (bigramEntry != null) {
          tokens.add(
            SignToken(
              gloss: bigramEntry.gloss,
              assetPath: bigramEntry.assetPath,
              durationMs: bigramEntry.durationMs,
              isSupported: true,
            ),
          );
          index += 2;
          continue;
        }
      }

      final word = normalizedWords[index];
      final entry = IslVocabulary.byTrigger[word];
      if (entry != null) {
        tokens.add(
          SignToken(
            gloss: entry.gloss,
            assetPath: entry.assetPath,
            durationMs: entry.durationMs,
            isSupported: true,
          ),
        );
      } else {
        // Never silently drop unsupported words; emit explicit fallback metadata.
        tokens.add(
          SignToken(
            gloss: word.toUpperCase(),
            assetPath: null,
            durationMs: 1200,
            isSupported: false,
          ),
        );
        unsupportedWords.add(word);
      }
      index += 1;
    }

    return SignSequenceResult(
      sourceText: text,
      tokens: tokens,
      unsupportedWords: unsupportedWords,
    );
  }
}
