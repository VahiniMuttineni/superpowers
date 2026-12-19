/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// Editable input payload for creating or updating an AAC quick phrase.
abstract class QuickPhraseInput
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  QuickPhraseInput._({
    required this.label,
    required this.phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
  }) : category = category ?? 'general',
       locale = locale ?? 'en',
       sortOrder = sortOrder ?? 0,
       isFavorite = isFavorite ?? false;

  factory QuickPhraseInput({
    required String label,
    required String phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
  }) = _QuickPhraseInputImpl;

  factory QuickPhraseInput.fromJson(Map<String, dynamic> jsonSerialization) {
    return QuickPhraseInput(
      label: jsonSerialization['label'] as String,
      phraseText: jsonSerialization['phraseText'] as String,
      category: jsonSerialization['category'] as String?,
      locale: jsonSerialization['locale'] as String?,
      sortOrder: jsonSerialization['sortOrder'] as int?,
      isFavorite: jsonSerialization['isFavorite'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['isFavorite']),
    );
  }

  /// Short button label (validated server-side to 1 - 60 characters).
  String label;

  /// Full phrase text to speak or display (validated server-side to 1 - 300 characters).
  String phraseText;

  /// Lowercase category slug (1 - 32 characters; default 'general').
  String category;

  /// Phrase BCP-47 locale tag (max 16 characters; default 'en').
  String locale;

  /// Explicit display order index (>= 0).
  int sortOrder;

  /// Marks phrases pinned ahead of standard sort order.
  bool isFavorite;

  /// Returns a shallow copy of this [QuickPhraseInput]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  QuickPhraseInput copyWith({
    String? label,
    String? phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'QuickPhraseInput',
      'label': label,
      'phraseText': phraseText,
      'category': category,
      'locale': locale,
      'sortOrder': sortOrder,
      'isFavorite': isFavorite,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'QuickPhraseInput',
      'label': label,
      'phraseText': phraseText,
      'category': category,
      'locale': locale,
      'sortOrder': sortOrder,
      'isFavorite': isFavorite,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _QuickPhraseInputImpl extends QuickPhraseInput {
  _QuickPhraseInputImpl({
    required String label,
    required String phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
  }) : super._(
         label: label,
         phraseText: phraseText,
         category: category,
         locale: locale,
         sortOrder: sortOrder,
         isFavorite: isFavorite,
       );

  /// Returns a shallow copy of this [QuickPhraseInput]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  QuickPhraseInput copyWith({
    String? label,
    String? phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
  }) {
    return QuickPhraseInput(
      label: label ?? this.label,
      phraseText: phraseText ?? this.phraseText,
      category: category ?? this.category,
      locale: locale ?? this.locale,
      sortOrder: sortOrder ?? this.sortOrder,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
