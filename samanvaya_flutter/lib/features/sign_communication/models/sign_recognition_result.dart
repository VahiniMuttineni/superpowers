import 'package:flutter/foundation.dart';

/// Represents a single gesture prediction from [SignRecognitionService].
///
/// Unsupported or low-confidence detections set [isSupported] to `false` rather
/// than fabricating translations.
@immutable
class SignRecognitionResult {
  const SignRecognitionResult({
    required this.gloss,
    required this.text,
    required this.confidence,
    required this.isSupported,
    required this.timestamp,
  });

  final String gloss;
  final String text;
  final double confidence;
  final bool isSupported;
  final DateTime timestamp;

  SignRecognitionResult copyWith({
    String? gloss,
    String? text,
    double? confidence,
    bool? isSupported,
    DateTime? timestamp,
  }) {
    return SignRecognitionResult(
      gloss: gloss ?? this.gloss,
      text: text ?? this.text,
      confidence: confidence ?? this.confidence,
      isSupported: isSupported ?? this.isSupported,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SignRecognitionResult &&
            runtimeType == other.runtimeType &&
            gloss == other.gloss &&
            text == other.text &&
            confidence == other.confidence &&
            isSupported == other.isSupported &&
            timestamp == other.timestamp;
  }

  @override
  int get hashCode =>
      Object.hash(gloss, text, confidence, isSupported, timestamp);

  @override
  String toString() =>
      'SignRecognitionResult(gloss: $gloss, text: $text, '
      'confidence: $confidence, isSupported: $isSupported, '
      'timestamp: $timestamp)';
}
