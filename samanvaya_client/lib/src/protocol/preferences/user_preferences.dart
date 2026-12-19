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

/// Per-user accessibility, sensory-friendly, language, and alert delivery preferences.
abstract class UserPreferences
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  UserPreferences._({
    this.id,
    required this.authUserId,
    this.authUser,
    String? preferredLanguage,
    this.voiceLocale,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : preferredLanguage = preferredLanguage ?? 'en',
       textScale = textScale ?? 1.0,
       highContrast = highContrast ?? false,
       reduceMotion = reduceMotion ?? false,
       sensoryFriendlyMode = sensoryFriendlyMode ?? false,
       simplifiedLayout = simplifiedLayout ?? false,
       captionsEnabled = captionsEnabled ?? true,
       audioAlertsEnabled = audioAlertsEnabled ?? true,
       hapticAlertsEnabled = hapticAlertsEnabled ?? true,
       visualAlertsEnabled = visualAlertsEnabled ?? true,
       version = version ?? 1,
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  factory UserPreferences({
    int? id,
    required _isc.UuidValue authUserId,
    _iacc.AuthUser? authUser,
    String? preferredLanguage,
    String? voiceLocale,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _UserPreferencesImpl;

  factory UserPreferences.fromJson(Map<String, dynamic> jsonSerialization) {
    return UserPreferences(
      id: jsonSerialization['id'] as int?,
      authUserId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      authUser: jsonSerialization['authUser'] == null
          ? null
          : _iw536qmh.Protocol().deserialize<_iacc.AuthUser>(
              jsonSerialization['authUser'],
            ),
      preferredLanguage: jsonSerialization['preferredLanguage'] as String?,
      voiceLocale: jsonSerialization['voiceLocale'] as String?,
      textScale: (jsonSerialization['textScale'] as num?)?.toDouble(),
      highContrast: jsonSerialization['highContrast'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['highContrast']),
      reduceMotion: jsonSerialization['reduceMotion'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['reduceMotion']),
      sensoryFriendlyMode: jsonSerialization['sensoryFriendlyMode'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['sensoryFriendlyMode'],
            ),
      simplifiedLayout: jsonSerialization['simplifiedLayout'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['simplifiedLayout'],
            ),
      captionsEnabled: jsonSerialization['captionsEnabled'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['captionsEnabled'],
            ),
      audioAlertsEnabled: jsonSerialization['audioAlertsEnabled'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['audioAlertsEnabled'],
            ),
      hapticAlertsEnabled: jsonSerialization['hapticAlertsEnabled'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['hapticAlertsEnabled'],
            ),
      visualAlertsEnabled: jsonSerialization['visualAlertsEnabled'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['visualAlertsEnabled'],
            ),
      version: jsonSerialization['version'] as int?,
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

  /// Preferred UI and content language (BCP-47 tag, e.g. 'en').
  String preferredLanguage;

  /// Optional speech/voice locale (BCP-47 tag); null falls back to preferredLanguage.
  String? voiceLocale;

  /// Relative text scaling multiplier (validated server-side to 0.8 - 2.0).
  double textScale;

  /// Enables high-contrast visual theme.
  bool highContrast;

  /// Reduces non-essential animations and transitions.
  bool reduceMotion;

  /// Enables calmer, lower-stimulation UI defaults.
  bool sensoryFriendlyMode;

  /// Reduces visual clutter with simplified layout spacing.
  bool simplifiedLayout;

  /// Enables captions/subtitles where supported.
  bool captionsEnabled;

  /// Enables spoken or audio alert cues.
  bool audioAlertsEnabled;

  /// Enables haptic/vibration alert cues.
  bool hapticAlertsEnabled;

  /// Enables visual banner/flash alert cues.
  bool visualAlertsEnabled;

  /// Server-authoritative version incremented on every persisted write.
  int version;

  /// Record creation timestamp (UTC, set on insert).
  DateTime createdAt;

  /// Last update timestamp (UTC, refreshed server-side on every write).
  DateTime updatedAt;

  /// Returns a shallow copy of this [UserPreferences]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  UserPreferences copyWith({
    int? id,
    _isc.UuidValue? authUserId,
    _iacc.AuthUser? authUser = const _UndefinedUserPreferences$authUser(),
    String? preferredLanguage,
    String? voiceLocale,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'UserPreferences',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      if (authUser != null) 'authUser': authUser?.toJson(),
      'preferredLanguage': preferredLanguage,
      if (voiceLocale != null) 'voiceLocale': voiceLocale,
      'textScale': textScale,
      'highContrast': highContrast,
      'reduceMotion': reduceMotion,
      'sensoryFriendlyMode': sensoryFriendlyMode,
      'simplifiedLayout': simplifiedLayout,
      'captionsEnabled': captionsEnabled,
      'audioAlertsEnabled': audioAlertsEnabled,
      'hapticAlertsEnabled': hapticAlertsEnabled,
      'visualAlertsEnabled': visualAlertsEnabled,
      'version': version,
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'UserPreferences',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      if (authUser != null) 'authUser': authUser?.toJson(),
      'preferredLanguage': preferredLanguage,
      if (voiceLocale != null) 'voiceLocale': voiceLocale,
      'textScale': textScale,
      'highContrast': highContrast,
      'reduceMotion': reduceMotion,
      'sensoryFriendlyMode': sensoryFriendlyMode,
      'simplifiedLayout': simplifiedLayout,
      'captionsEnabled': captionsEnabled,
      'audioAlertsEnabled': audioAlertsEnabled,
      'hapticAlertsEnabled': hapticAlertsEnabled,
      'visualAlertsEnabled': visualAlertsEnabled,
      'version': version,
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

class _UndefinedUserPreferences$authUser extends _isc.UndefinedSentinel
    implements _iacc.AuthUser {
  const _UndefinedUserPreferences$authUser();
}

class _UserPreferencesImpl extends UserPreferences {
  _UserPreferencesImpl({
    int? id,
    required _isc.UuidValue authUserId,
    _iacc.AuthUser? authUser,
    String? preferredLanguage,
    String? voiceLocale,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         authUser: authUser,
         preferredLanguage: preferredLanguage,
         voiceLocale: voiceLocale,
         textScale: textScale,
         highContrast: highContrast,
         reduceMotion: reduceMotion,
         sensoryFriendlyMode: sensoryFriendlyMode,
         simplifiedLayout: simplifiedLayout,
         captionsEnabled: captionsEnabled,
         audioAlertsEnabled: audioAlertsEnabled,
         hapticAlertsEnabled: hapticAlertsEnabled,
         visualAlertsEnabled: visualAlertsEnabled,
         version: version,
         createdAt: createdAt,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [UserPreferences]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  UserPreferences copyWith({
    Object? id = _Undefined,
    _isc.UuidValue? authUserId,
    _iacc.AuthUser? authUser = const _UndefinedUserPreferences$authUser(),
    String? preferredLanguage,
    Object? voiceLocale = _Undefined,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
    int? version,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserPreferences(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      authUser: authUser is _isc.UndefinedSentinel
          ? this.authUser?.copyWith()
          : authUser,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      voiceLocale: voiceLocale is String? ? voiceLocale : this.voiceLocale,
      textScale: textScale ?? this.textScale,
      highContrast: highContrast ?? this.highContrast,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      sensoryFriendlyMode: sensoryFriendlyMode ?? this.sensoryFriendlyMode,
      simplifiedLayout: simplifiedLayout ?? this.simplifiedLayout,
      captionsEnabled: captionsEnabled ?? this.captionsEnabled,
      audioAlertsEnabled: audioAlertsEnabled ?? this.audioAlertsEnabled,
      hapticAlertsEnabled: hapticAlertsEnabled ?? this.hapticAlertsEnabled,
      visualAlertsEnabled: visualAlertsEnabled ?? this.visualAlertsEnabled,
      version: version ?? this.version,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
