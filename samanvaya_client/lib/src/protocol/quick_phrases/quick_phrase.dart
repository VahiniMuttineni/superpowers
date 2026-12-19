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
import 'package:samanvaya_client/src/protocol/protocol.dart' as _iw536qmh;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// Saved AAC quick-communication phrase owned by an authenticated user.
abstract class QuickPhrase
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  QuickPhrase._({
    this.id,
    required this.authUserId,
    this.authUser,
    required this.label,
    required this.phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : category = category ?? 'general',
       locale = locale ?? 'en',
       sortOrder = sortOrder ?? 0,
       isFavorite = isFavorite ?? false,
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory QuickPhrase({
    int? id,
    required _isc.UuidValue authUserId,
    _iacc.AuthUser? authUser,
    required String label,
    required String phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _QuickPhraseImpl;

  factory QuickPhrase.fromJson(Map<String, dynamic> jsonSerialization) {
    return QuickPhrase(
      id: jsonSerialization['id'] as int?,
      authUserId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      authUser: jsonSerialization['authUser'] == null
          ? null
          : _iw536qmh.Protocol().deserialize<_iacc.AuthUser>(
              jsonSerialization['authUser'],
            ),
      label: jsonSerialization['label'] as String,
      phraseText: jsonSerialization['phraseText'] as String,
      category: jsonSerialization['category'] as String?,
      locale: jsonSerialization['locale'] as String?,
      sortOrder: jsonSerialization['sortOrder'] as int?,
      isFavorite: jsonSerialization['isFavorite'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['isFavorite']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      updatedAt: jsonSerialization['updatedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['updatedAt']),
    );
  }

  /// Standard integer primary key.
  int? id;

  _isc.UuidValue authUserId;

  /// Owning authenticated user (generates non-null UUID foreign key authUserId).
  _iacc.AuthUser? authUser;

  /// Short button label (validated server-side to 1 - 60 characters).
  String label;

  /// Full phrase text to speak or display (validated server-side to 1 - 300 characters).
  String phraseText;

  /// Lowercase category slug (default 'general').
  String category;

  /// Phrase BCP-47 locale tag (default 'en').
  String locale;

  /// Explicit display order index (>= 0).
  int sortOrder;

  /// Marks phrases pinned ahead of standard sort order.
  bool isFavorite;

  /// Record creation timestamp (UTC, set on insert).
  DateTime createdAt;

  /// Last update timestamp (UTC, refreshed server-side on every write).
  DateTime updatedAt;

  /// Returns a shallow copy of this [QuickPhrase]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  QuickPhrase copyWith({
    int? id,
    _isc.UuidValue? authUserId,
    _iacc.AuthUser? authUser = const _UndefinedQuickPhrase$authUser(),
    String? label,
    String? phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'QuickPhrase',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      if (authUser != null) 'authUser': authUser?.toJson(),
      'label': label,
      'phraseText': phraseText,
      'category': category,
      'locale': locale,
      'sortOrder': sortOrder,
      'isFavorite': isFavorite,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'QuickPhrase',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      if (authUser != null) 'authUser': authUser?.toJson(),
      'label': label,
      'phraseText': phraseText,
      'category': category,
      'locale': locale,
      'sortOrder': sortOrder,
      'isFavorite': isFavorite,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedQuickPhrase$authUser extends _isc.UndefinedSentinel
    implements _iacc.AuthUser {
  const _UndefinedQuickPhrase$authUser();
}

class _QuickPhraseImpl extends QuickPhrase {
  _QuickPhraseImpl({
    int? id,
    required _isc.UuidValue authUserId,
    _iacc.AuthUser? authUser,
    required String label,
    required String phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         authUser: authUser,
         label: label,
         phraseText: phraseText,
         category: category,
         locale: locale,
         sortOrder: sortOrder,
         isFavorite: isFavorite,
         createdAt: createdAt,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [QuickPhrase]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  QuickPhrase copyWith({
    Object? id = _Undefined,
    _isc.UuidValue? authUserId,
    _iacc.AuthUser? authUser = const _UndefinedQuickPhrase$authUser(),
    String? label,
    String? phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return QuickPhrase(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      authUser: authUser is _isc.UndefinedSentinel
          ? this.authUser?.copyWith()
          : authUser,
      label: label ?? this.label,
      phraseText: phraseText ?? this.phraseText,
      category: category ?? this.category,
      locale: locale ?? this.locale,
      sortOrder: sortOrder ?? this.sortOrder,
      isFavorite: isFavorite ?? this.isFavorite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
