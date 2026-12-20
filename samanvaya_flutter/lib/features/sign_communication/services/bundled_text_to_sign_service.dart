import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/sign_token.dart';
import 'isl_animation_loader.dart';
import 'text_to_sign_service.dart';

/// Metadata entry for a verified ISL word sign animation.
@immutable
class BundledIslWordEntry {
  const BundledIslWordEntry({
    required this.gloss,
    required this.assetPath,
    required this.durationMs,
    required this.triggers,
    this.isSignerValidated = false,
  });

  final String gloss;
  final String assetPath;
  final int durationMs;
  final List<String> triggers;
  final bool isSignerValidated;
}

/// Metadata entry for an A–Z ISL fingerspelling fallback animation.
@immutable
class BundledIslAlphabetEntry {
  const BundledIslAlphabetEntry({
    required this.letter,
    required this.assetPath,
    required this.durationMs,
    this.isSignerValidated = false,
  });

  final String letter;
  final String assetPath;
  final int durationMs;
  final bool isSignerValidated;
}

/// Explicit character-by-character fingerspelling fallback for an unsupported
/// word.
///
/// Fingerspelling uses verified ISL A–Z letter clips as a fallback aid and is
/// never equivalent to an ISL word or sentence translation.
@immutable
class FingerspellingFallback {
  FingerspellingFallback({
    required this.originalWord,
    required List<SignToken> tokens,
    required List<String> unsupportedCharacters,
  }) : tokens = List.unmodifiable(tokens),
       unsupportedCharacters = List.unmodifiable(unsupportedCharacters);

  static const String disclaimer =
      'Fingerspelling spells letters A–Z as a fallback and is not an ISL '
      'word or sentence translation.';

  final String originalWord;
  final List<SignToken> tokens;
  final List<String> unsupportedCharacters;

  bool get isWordTranslation => false;
  bool get hasUnsupportedCharacters => unsupportedCharacters.isNotEmpty;
}

/// [TextToSignService] backed by an explicitly verified ISL manifest
/// (`assets/sign_animations/isl_vocabulary_manifest.json`).
///
/// Safety rule: Sign-Kit-derived animation JSONs are excluded from repository
/// commits until redistribution rights are confirmed. Calling the default
/// [BundledTextToSignService] constructor without verified entries (or calling
/// [loadFromAssetBundle] when assets are excluded/missing) leaves
/// [isAnimationPackAvailable] as `false` and returns explicit unsupported
/// text-fallback tokens (`isSupported: false`, `assetPath: null`) rather than
/// silently referencing nonexistent files.
class BundledTextToSignService implements TextToSignService {
  BundledTextToSignService({
    List<BundledIslWordEntry>? wordEntries,
    List<BundledIslAlphabetEntry>? alphabetEntries,
    bool? isAnimationPackAvailable,
    String? availabilityMessage,
    this.unsupportedFallbackDurationMs = 1200,
    this.requireSignerValidationForSupport = true,
  }) : _wordEntries = List.unmodifiable(wordEntries ?? const []),
       _alphabetEntries = List.unmodifiable(alphabetEntries ?? const []),
       isAnimationPackAvailable =
           isAnimationPackAvailable ??
           ((wordEntries != null && wordEntries.isNotEmpty) ||
               (alphabetEntries != null && alphabetEntries.isNotEmpty)),
       availabilityMessage =
           availabilityMessage ??
           (((wordEntries == null || wordEntries.isEmpty) &&
                   (alphabetEntries == null || alphabetEntries.isEmpty))
               ? defaultUnavailableMessage
               : null) {
    final triggerLookup = <String, BundledIslWordEntry>{};
    for (final entry in _wordEntries) {
      for (final trigger in entry.triggers) {
        final normalized = trigger.trim().toLowerCase();
        if (normalized.isNotEmpty) {
          triggerLookup[normalized] = entry;
        }
      }
    }
    _wordByTrigger = Map.unmodifiable(triggerLookup);
    _alphabetByLetter = Map.unmodifiable({
      for (final entry in _alphabetEntries)
        entry.letter.trim().toUpperCase(): entry,
    });
    _supportedVocabulary = List.unmodifiable(
      _wordEntries.map((entry) => entry.gloss),
    );
    _supportedAlphabets = List.unmodifiable(
      _alphabetEntries.map((entry) => entry.letter),
    );
  }

  /// Explicit unavailable instance returned when animation JSON clips are
  /// excluded pending licensing or missing from the asset bundle.
  factory BundledTextToSignService.unavailable({
    String? availabilityMessage,
    int unsupportedFallbackDurationMs = 1200,
  }) {
    return BundledTextToSignService(
      wordEntries: const [],
      alphabetEntries: const [],
      isAnimationPackAvailable: false,
      availabilityMessage: availabilityMessage ?? defaultUnavailableMessage,
      unsupportedFallbackDurationMs: unsupportedFallbackDurationMs,
    );
  }

  static const String defaultUnavailableMessage =
      'Bundled ISL keyframe animation clips are unavailable (excluded pending '
      'licensing confirmation). Showing explicit text fallback without guessing signs.';

  /// Parses a manifest JSON payload matching
  /// `assets/sign_animations/isl_vocabulary_manifest.json`.
  ///
  /// Respects `"assetsIncluded": false` and per-entry `"available": false` so
  /// excluded/unlicensed clip entries are never exposed as playable assets.
  factory BundledTextToSignService.fromManifestJson(String jsonString) {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('ISL manifest root must be a JSON object.');
    }

    final assetsIncluded = decoded['assetsIncluded'] as bool? ?? true;
    final licensingNote = (decoded['licensingNote'] as String?)?.trim();
    if (!assetsIncluded) {
      return BundledTextToSignService.unavailable(
        availabilityMessage: (licensingNote != null && licensingNote.isNotEmpty)
            ? licensingNote
            : defaultUnavailableMessage,
      );
    }

    final rawWords = decoded['words'];
    if (rawWords is! List) {
      throw const FormatException('ISL manifest must define a "words" list.');
    }

    final words = <BundledIslWordEntry>[];
    for (final item in rawWords) {
      if (item is! Map<String, dynamic>) {
        continue;
      }
      if (item['available'] == false) {
        continue;
      }
      final gloss = (item['gloss'] as String?)?.trim() ?? '';
      final assetPath = (item['assetPath'] as String?)?.trim() ?? '';
      final durationMs = (item['durationMs'] as num?)?.toInt() ?? 1500;
      final rawTriggers = item['triggers'];
      final triggers = rawTriggers is List
          ? rawTriggers
                .whereType<String>()
                .map((t) => t.trim().toLowerCase())
                .where((t) => t.isNotEmpty)
                .toList()
          : <String>[gloss.toLowerCase()];
      final isSignerValidated = item['signerValidated'] as bool? ?? false;
      if (gloss.isNotEmpty && assetPath.isNotEmpty) {
        words.add(
          BundledIslWordEntry(
            gloss: gloss,
            assetPath: assetPath,
            durationMs: durationMs > 0 ? durationMs : 1500,
            triggers: triggers,
            isSignerValidated: isSignerValidated,
          ),
        );
      }
    }

    final rawAlphabets = decoded['alphabets'];
    final alphabets = <BundledIslAlphabetEntry>[];
    if (rawAlphabets is List) {
      for (final item in rawAlphabets) {
        if (item is! Map<String, dynamic>) {
          continue;
        }
        if (item['available'] == false) {
          continue;
        }
        final letter = (item['letter'] as String?)?.trim().toUpperCase() ?? '';
        final assetPath = (item['assetPath'] as String?)?.trim() ?? '';
        final durationMs = (item['durationMs'] as num?)?.toInt() ?? 900;
        final isSignerValidated = item['signerValidated'] as bool? ?? false;
        if (letter.length == 1 && assetPath.isNotEmpty) {
          alphabets.add(
            BundledIslAlphabetEntry(
              letter: letter,
              assetPath: assetPath,
              durationMs: durationMs > 0 ? durationMs : 900,
              isSignerValidated: isSignerValidated,
            ),
          );
        }
      }
    }

    return BundledTextToSignService(
      wordEntries: words,
      alphabetEntries: alphabets,
      isAnimationPackAvailable: words.isNotEmpty || alphabets.isNotEmpty,
    );
  }

  /// Loads and verifies animation availability directly against [bundle].
  ///
  /// Returns [BundledTextToSignService.unavailable] whenever the manifest is
  /// missing, marked `assetsIncluded: false`, or `default_pose.json` / clip
  /// JSONs are absent from [bundle].
  static Future<BundledTextToSignService> loadFromAssetBundle([
    AssetBundle? bundle,
  ]) async {
    final targetBundle = bundle ?? rootBundle;
    final loader = IslAnimationLoader(bundle: targetBundle);
    try {
      final jsonString = await targetBundle.loadString(manifestAssetPath);
      final parsed = BundledTextToSignService.fromManifestJson(jsonString);
      if (!parsed.isAnimationPackAvailable) {
        return parsed;
      }

      final decoded = jsonDecode(jsonString);
      if (decoded is Map<String, dynamic>) {
        final rawDefaultPose = decoded['defaultPose'];
        if (rawDefaultPose is Map<String, dynamic>) {
          if (rawDefaultPose['available'] == false) {
            return BundledTextToSignService.unavailable();
          }
          final defaultPath =
              (rawDefaultPose['assetPath'] as String?)?.trim() ?? '';
          if (defaultPath.isNotEmpty && !(await loader.hasAsset(defaultPath))) {
            return BundledTextToSignService.unavailable(
              availabilityMessage:
                  'ISL default pose animation "$defaultPath" is missing from asset bundle.',
            );
          }
        }
      }

      final verifiedWords = <BundledIslWordEntry>[];
      for (final word in parsed._wordEntries) {
        if (await loader.hasAsset(word.assetPath)) {
          verifiedWords.add(word);
        }
      }

      final verifiedAlphabets = <BundledIslAlphabetEntry>[];
      for (final alpha in parsed._alphabetEntries) {
        if (await loader.hasAsset(alpha.assetPath)) {
          verifiedAlphabets.add(alpha);
        }
      }

      if (verifiedWords.isEmpty && verifiedAlphabets.isEmpty) {
        return BundledTextToSignService.unavailable();
      }

      return BundledTextToSignService(
        wordEntries: verifiedWords,
        alphabetEntries: verifiedAlphabets,
        isAnimationPackAvailable: true,
      );
    } catch (_) {
      return BundledTextToSignService.unavailable();
    }
  }

  static const String manifestAssetPath =
      'assets/sign_animations/isl_vocabulary_manifest.json';

  static final RegExp _separatorPattern = RegExp(
    r'[\s\u00A0,.;:!?()\[\]{}"“”/\\—–|]+',
  );
  static final RegExp _edgePunctuation = RegExp(
    r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$',
    unicode: true,
  );

  final List<BundledIslWordEntry> _wordEntries;
  final List<BundledIslAlphabetEntry> _alphabetEntries;
  final bool isAnimationPackAvailable;
  final String? availabilityMessage;
  final int unsupportedFallbackDurationMs;

  /// When `true` (default), entries with `isSignerValidated == false` stay
  /// strictly gated as `isSupported: false` during production conversion so
  /// unvalidated drafts can never masquerade as supported ISL translations.
  final bool requireSignerValidationForSupport;

  late final Map<String, BundledIslWordEntry> _wordByTrigger;
  late final Map<String, BundledIslAlphabetEntry> _alphabetByLetter;
  late final List<String> _supportedVocabulary;
  late final List<String> _supportedAlphabets;

  @override
  List<String> get supportedVocabulary => _supportedVocabulary;

  /// Immutable word entries with explicit signer-validation flags so callers
  /// never conflate loadable asset metadata with verified ISL accuracy.
  List<BundledIslWordEntry> get wordEntries => _wordEntries;

  /// Immutable alphabet entries for optional A–Z fingerspelling fallback.
  List<BundledIslAlphabetEntry> get alphabetEntries => _alphabetEntries;

  /// Verified A–Z ISL fingerspelling fallback letters.
  ///
  /// These are not word-level translations and are exposed solely for explicit
  /// character-by-character fingerspelling fallback via
  /// [buildFingerspellingFallback].
  List<String> get supportedAlphabets => _supportedAlphabets;

  @override
  SignSequenceResult convert(String text, {String? locale}) {
    final normalizedWords = _tokenizeWords(text);
    if (normalizedWords.isEmpty) {
      return SignSequenceResult(
        sourceText: text,
        tokens: const [],
        unsupportedWords: const [],
      );
    }

    final isEnglishLocale = _isEnglishLocale(locale);
    final tokens = <SignToken>[];
    final unsupportedWords = <String>[];

    var index = 0;
    while (index < normalizedWords.length) {
      if (isEnglishLocale && index + 1 < normalizedWords.length) {
        final bigram =
            '${normalizedWords[index]} ${normalizedWords[index + 1]}';
        final bigramEntry = _wordByTrigger[bigram];
        if (bigramEntry != null) {
          final isApproved =
              !requireSignerValidationForSupport ||
              bigramEntry.isSignerValidated;
          tokens.add(
            SignToken(
              gloss: bigramEntry.gloss,
              assetPath: isApproved ? bigramEntry.assetPath : null,
              durationMs: bigramEntry.durationMs,
              isSupported: isApproved,
            ),
          );
          if (!isApproved) {
            unsupportedWords.add(bigram);
          }
          index += 2;
          continue;
        }
      }

      final word = normalizedWords[index];
      final entry = isEnglishLocale ? _wordByTrigger[word] : null;
      if (entry != null) {
        final isApproved =
            !requireSignerValidationForSupport || entry.isSignerValidated;
        tokens.add(
          SignToken(
            gloss: entry.gloss,
            assetPath: isApproved ? entry.assetPath : null,
            durationMs: entry.durationMs,
            isSupported: isApproved,
          ),
        );
        if (!isApproved) {
          unsupportedWords.add(word);
        }
      } else {
        tokens.add(
          SignToken(
            gloss: word.toUpperCase(),
            assetPath: null,
            durationMs: unsupportedFallbackDurationMs,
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

  /// Converts an unsupported word into character-by-character ISL A–Z
  /// fingerspelling fallback tokens.
  ///
  /// Non-ASCII-letter characters (digits, hyphens, apostrophes) are preserved
  /// as `isSupported: false` tokens and listed in
  /// [FingerspellingFallback.unsupportedCharacters].
  FingerspellingFallback buildFingerspellingFallback(String word) {
    final cleaned = word.trim().replaceAll(_edgePunctuation, '');
    if (cleaned.isEmpty) {
      return FingerspellingFallback(
        originalWord: word,
        tokens: const [],
        unsupportedCharacters: const [],
      );
    }

    final letterTokens = <SignToken>[];
    final unsupportedChars = <String>[];

    for (final rune in cleaned.runes) {
      final char = String.fromCharCode(rune);
      final upper = char.toUpperCase();
      final alphaEntry = _alphabetByLetter[upper];
      if (alphaEntry != null) {
        letterTokens.add(
          SignToken(
            gloss: alphaEntry.letter,
            assetPath: alphaEntry.assetPath,
            durationMs: alphaEntry.durationMs,
            isSupported: true,
          ),
        );
      } else {
        letterTokens.add(
          SignToken(
            gloss: upper,
            assetPath: null,
            durationMs: 900,
            isSupported: false,
          ),
        );
        unsupportedChars.add(char);
      }
    }

    return FingerspellingFallback(
      originalWord: word,
      tokens: letterTokens,
      unsupportedCharacters: unsupportedChars,
    );
  }

  /// Extracts unique non-whitespace punctuation symbols stripped during
  /// tokenization (e.g., `"shall we be friends ?"` -> `['?']`) so callers can
  /// report ignored characters without crashing or polluting sign queues.
  static List<String> extractSkippedPunctuation(String text) {
    final seen = <String>{};
    final out = <String>[];
    final punctPattern = RegExp(r'[^\p{L}\p{N}\s]', unicode: true);
    for (final match in punctPattern.allMatches(text)) {
      final symbol = match.group(0);
      if (symbol != null && seen.add(symbol)) {
        out.add(symbol);
      }
    }
    return List.unmodifiable(out);
  }

  List<String> _tokenizeWords(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const [];
    }

    final parts = trimmed.split(_separatorPattern);
    final normalized = <String>[];
    for (final part in parts) {
      final cleaned = part.replaceAll(_edgePunctuation, '').toLowerCase();
      if (cleaned.isNotEmpty) {
        normalized.add(cleaned);
      }
    }
    return normalized;
  }

  bool _isEnglishLocale(String? locale) {
    if (locale == null || locale.trim().isEmpty) {
      return true;
    }
    final normalized = locale.trim().toLowerCase();
    return normalized == 'en' ||
        normalized.startsWith('en-') ||
        normalized.startsWith('en_');
  }
}
