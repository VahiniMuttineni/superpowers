import 'package:flutter/foundation.dart';

/// Represents a single live caption emission from [SpeechToTextService].
///
/// Caption segments are strictly ephemeral and remain in memory only.
@immutable
class CaptionSegment {
  const CaptionSegment({
    required this.text,
    required this.isFinal,
    required this.locale,
    required this.timestamp,
  });

  final String text;
  final bool isFinal;
  final String locale;
  final DateTime timestamp;

  CaptionSegment copyWith({
    String? text,
    bool? isFinal,
    String? locale,
    DateTime? timestamp,
  }) {
    return CaptionSegment(
      text: text ?? this.text,
      isFinal: isFinal ?? this.isFinal,
      locale: locale ?? this.locale,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is CaptionSegment &&
            runtimeType == other.runtimeType &&
            text == other.text &&
            isFinal == other.isFinal &&
            locale == other.locale &&
            timestamp == other.timestamp;
  }

  @override
  int get hashCode => Object.hash(text, isFinal, locale, timestamp);

  @override
  String toString() =>
      'CaptionSegment(text: $text, isFinal: $isFinal, locale: $locale, '
      'timestamp: $timestamp)';
}
