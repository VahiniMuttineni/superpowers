import 'package:flutter/foundation.dart';

/// Represents one sign token produced by [TextToSignService].
@immutable
class SignToken {
  const SignToken({
    required this.gloss,
    required this.assetPath,
    required this.durationMs,
    required this.isSupported,
  });

  final String gloss;
  final String? assetPath;
  final int durationMs;
  final bool isSupported;

  SignToken copyWith({
    String? gloss,
    String? assetPath,
    bool clearAssetPath = false,
    int? durationMs,
    bool? isSupported,
  }) {
    return SignToken(
      gloss: gloss ?? this.gloss,
      assetPath: clearAssetPath ? null : (assetPath ?? this.assetPath),
      durationMs: durationMs ?? this.durationMs,
      isSupported: isSupported ?? this.isSupported,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SignToken &&
            runtimeType == other.runtimeType &&
            gloss == other.gloss &&
            assetPath == other.assetPath &&
            durationMs == other.durationMs &&
            isSupported == other.isSupported;
  }

  @override
  int get hashCode => Object.hash(gloss, assetPath, durationMs, isSupported);

  @override
  String toString() =>
      'SignToken(gloss: $gloss, assetPath: $assetPath, '
      'durationMs: $durationMs, isSupported: $isSupported)';
}

/// Output sequence from [TextToSignService.convert].
///
/// Unsupported words are preserved in both [tokens] (with `isSupported: false`)
/// and [unsupportedWords] rather than being silently dropped.
@immutable
class SignSequenceResult {
  SignSequenceResult({
    required this.sourceText,
    required List<SignToken> tokens,
    required List<String> unsupportedWords,
  }) : tokens = List.unmodifiable(tokens),
       unsupportedWords = List.unmodifiable(unsupportedWords);

  final String sourceText;
  final List<SignToken> tokens;
  final List<String> unsupportedWords;

  bool get hasUnsupportedWords => unsupportedWords.isNotEmpty;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SignSequenceResult &&
            runtimeType == other.runtimeType &&
            sourceText == other.sourceText &&
            listEquals(tokens, other.tokens) &&
            listEquals(unsupportedWords, other.unsupportedWords);
  }

  @override
  int get hashCode => Object.hash(
    sourceText,
    Object.hashAll(tokens),
    Object.hashAll(unsupportedWords),
  );

  @override
  String toString() =>
      'SignSequenceResult(sourceText: $sourceText, tokens: $tokens, '
      'unsupportedWords: $unsupportedWords)';
}
