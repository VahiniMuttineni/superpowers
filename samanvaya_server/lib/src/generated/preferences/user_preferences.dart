/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_null_comparison

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'package:samanvaya_server/src/generated/protocol.dart' as _ipkybqm8;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;

/// Per-user accessibility, sensory-friendly, language, and alert delivery preferences.
abstract class UserPreferences
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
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
    required _is.UuidValue authUserId,
    _iacs.AuthUser? authUser,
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
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      authUser: jsonSerialization['authUser'] == null
          ? null
          : _ipkybqm8.Protocol().deserialize<_iacs.AuthUser>(
              jsonSerialization['authUser'],
            ),
      preferredLanguage: jsonSerialization['preferredLanguage'] as String?,
      voiceLocale: jsonSerialization['voiceLocale'] as String?,
      textScale: (jsonSerialization['textScale'] as num?)?.toDouble(),
      highContrast: jsonSerialization['highContrast'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(jsonSerialization['highContrast']),
      reduceMotion: jsonSerialization['reduceMotion'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(jsonSerialization['reduceMotion']),
      sensoryFriendlyMode: jsonSerialization['sensoryFriendlyMode'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(
              jsonSerialization['sensoryFriendlyMode'],
            ),
      simplifiedLayout: jsonSerialization['simplifiedLayout'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(
              jsonSerialization['simplifiedLayout'],
            ),
      captionsEnabled: jsonSerialization['captionsEnabled'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(
              jsonSerialization['captionsEnabled'],
            ),
      audioAlertsEnabled: jsonSerialization['audioAlertsEnabled'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(
              jsonSerialization['audioAlertsEnabled'],
            ),
      hapticAlertsEnabled: jsonSerialization['hapticAlertsEnabled'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(
              jsonSerialization['hapticAlertsEnabled'],
            ),
      visualAlertsEnabled: jsonSerialization['visualAlertsEnabled'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(
              jsonSerialization['visualAlertsEnabled'],
            ),
      version: jsonSerialization['version'] as int?,
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      updatedAt: jsonSerialization['updatedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['updatedAt']),
    );
  }

  static final t = UserPreferencesTable();

  static const db = UserPreferencesRepository._();

  @override
  int? id;

  _is.UuidValue authUserId;

  /// Owning authenticated user (generates non-null UUID foreign key authUserId).
  _iacs.AuthUser? authUser;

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

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [UserPreferences]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  UserPreferences copyWith({
    int? id,
    _is.UuidValue? authUserId,
    _iacs.AuthUser? authUser = const _UndefinedUserPreferences$authUser(),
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

  static UserPreferencesInclude include({_iacs.AuthUserInclude? authUser}) {
    return UserPreferencesInclude._(authUser: authUser);
  }

  static UserPreferencesIncludeList includeList({
    _is.WhereExpressionBuilder<UserPreferencesTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<UserPreferencesTable>? orderBy,
    _is.OrderByListBuilder<UserPreferencesTable>? orderByList,
    UserPreferencesInclude? include,
  }) {
    return UserPreferencesIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(UserPreferences.t),
      orderByList: orderByList?.call(UserPreferences.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedUserPreferences$authUser extends _is.UndefinedSentinel
    implements _iacs.AuthUser {
  const _UndefinedUserPreferences$authUser();
}

class _UserPreferencesImpl extends UserPreferences {
  _UserPreferencesImpl({
    int? id,
    required _is.UuidValue authUserId,
    _iacs.AuthUser? authUser,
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
  @_is.useResult
  @override
  UserPreferences copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    _iacs.AuthUser? authUser = const _UndefinedUserPreferences$authUser(),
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
      authUser: authUser is _is.UndefinedSentinel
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

class UserPreferencesUpdateTable extends _is.UpdateTable<UserPreferencesTable> {
  UserPreferencesUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> preferredLanguage(String value) =>
      _is.ColumnValue(
        table.preferredLanguage,
        value,
      );

  _is.ColumnValue<String, String> voiceLocale(String? value) => _is.ColumnValue(
    table.voiceLocale,
    value,
  );

  _is.ColumnValue<double, double> textScale(double value) => _is.ColumnValue(
    table.textScale,
    value,
  );

  _is.ColumnValue<bool, bool> highContrast(bool value) => _is.ColumnValue(
    table.highContrast,
    value,
  );

  _is.ColumnValue<bool, bool> reduceMotion(bool value) => _is.ColumnValue(
    table.reduceMotion,
    value,
  );

  _is.ColumnValue<bool, bool> sensoryFriendlyMode(bool value) =>
      _is.ColumnValue(
        table.sensoryFriendlyMode,
        value,
      );

  _is.ColumnValue<bool, bool> simplifiedLayout(bool value) => _is.ColumnValue(
    table.simplifiedLayout,
    value,
  );

  _is.ColumnValue<bool, bool> captionsEnabled(bool value) => _is.ColumnValue(
    table.captionsEnabled,
    value,
  );

  _is.ColumnValue<bool, bool> audioAlertsEnabled(bool value) => _is.ColumnValue(
    table.audioAlertsEnabled,
    value,
  );

  _is.ColumnValue<bool, bool> hapticAlertsEnabled(bool value) =>
      _is.ColumnValue(
        table.hapticAlertsEnabled,
        value,
      );

  _is.ColumnValue<bool, bool> visualAlertsEnabled(bool value) =>
      _is.ColumnValue(
        table.visualAlertsEnabled,
        value,
      );

  _is.ColumnValue<int, int> version(int value) => _is.ColumnValue(
    table.version,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _is.ColumnValue(
        table.updatedAt,
        value,
      );
}

class UserPreferencesTable extends _is.Table<int?> {
  UserPreferencesTable({super.tableRelation})
    : super(tableName: 'user_preferences') {
    updateTable = UserPreferencesUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    preferredLanguage = _is.ColumnString(
      'preferredLanguage',
      this,
      hasDefault: true,
    );
    voiceLocale = _is.ColumnString(
      'voiceLocale',
      this,
    );
    textScale = _is.ColumnDouble(
      'textScale',
      this,
      hasDefault: true,
    );
    highContrast = _is.ColumnBool(
      'highContrast',
      this,
      hasDefault: true,
    );
    reduceMotion = _is.ColumnBool(
      'reduceMotion',
      this,
      hasDefault: true,
    );
    sensoryFriendlyMode = _is.ColumnBool(
      'sensoryFriendlyMode',
      this,
      hasDefault: true,
    );
    simplifiedLayout = _is.ColumnBool(
      'simplifiedLayout',
      this,
      hasDefault: true,
    );
    captionsEnabled = _is.ColumnBool(
      'captionsEnabled',
      this,
      hasDefault: true,
    );
    audioAlertsEnabled = _is.ColumnBool(
      'audioAlertsEnabled',
      this,
      hasDefault: true,
    );
    hapticAlertsEnabled = _is.ColumnBool(
      'hapticAlertsEnabled',
      this,
      hasDefault: true,
    );
    visualAlertsEnabled = _is.ColumnBool(
      'visualAlertsEnabled',
      this,
      hasDefault: true,
    );
    version = _is.ColumnInt(
      'version',
      this,
      hasDefault: true,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
      hasDefault: true,
    );
    updatedAt = _is.ColumnDateTime(
      'updatedAt',
      this,
      hasDefault: true,
    );
  }

  late final UserPreferencesUpdateTable updateTable;

  late final _is.ColumnUuid authUserId;

  /// Owning authenticated user (generates non-null UUID foreign key authUserId).
  _iacs.AuthUserTable? _authUser;

  /// Preferred UI and content language (BCP-47 tag, e.g. 'en').
  late final _is.ColumnString preferredLanguage;

  /// Optional speech/voice locale (BCP-47 tag); null falls back to preferredLanguage.
  late final _is.ColumnString voiceLocale;

  /// Relative text scaling multiplier (validated server-side to 0.8 - 2.0).
  late final _is.ColumnDouble textScale;

  /// Enables high-contrast visual theme.
  late final _is.ColumnBool highContrast;

  /// Reduces non-essential animations and transitions.
  late final _is.ColumnBool reduceMotion;

  /// Enables calmer, lower-stimulation UI defaults.
  late final _is.ColumnBool sensoryFriendlyMode;

  /// Reduces visual clutter with simplified layout spacing.
  late final _is.ColumnBool simplifiedLayout;

  /// Enables captions/subtitles where supported.
  late final _is.ColumnBool captionsEnabled;

  /// Enables spoken or audio alert cues.
  late final _is.ColumnBool audioAlertsEnabled;

  /// Enables haptic/vibration alert cues.
  late final _is.ColumnBool hapticAlertsEnabled;

  /// Enables visual banner/flash alert cues.
  late final _is.ColumnBool visualAlertsEnabled;

  /// Server-authoritative version incremented on every persisted write.
  late final _is.ColumnInt version;

  /// Record creation timestamp (UTC, set on insert).
  late final _is.ColumnDateTime createdAt;

  /// Last update timestamp (UTC, refreshed server-side on every write).
  late final _is.ColumnDateTime updatedAt;

  _iacs.AuthUserTable get authUser {
    if (_authUser != null) return _authUser!;
    _authUser = _is.createRelationTable(
      relationFieldName: 'authUser',
      field: UserPreferences.t.authUserId,
      foreignField: _iacs.AuthUser.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _iacs.AuthUserTable(tableRelation: foreignTableRelation),
    );
    return _authUser!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    preferredLanguage,
    voiceLocale,
    textScale,
    highContrast,
    reduceMotion,
    sensoryFriendlyMode,
    simplifiedLayout,
    captionsEnabled,
    audioAlertsEnabled,
    hapticAlertsEnabled,
    visualAlertsEnabled,
    version,
    createdAt,
    updatedAt,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'authUser') {
      return authUser;
    }
    return null;
  }
}

class UserPreferencesInclude extends _is.IncludeObject {
  UserPreferencesInclude._({_iacs.AuthUserInclude? authUser}) {
    _authUser = authUser;
  }

  _iacs.AuthUserInclude? _authUser;

  @override
  Map<String, _is.Include?> get includes => {'authUser': _authUser};

  @override
  _is.Table<int?> get table => UserPreferences.t;
}

class UserPreferencesIncludeList extends _is.IncludeList {
  UserPreferencesIncludeList._({
    _is.WhereExpressionBuilder<UserPreferencesTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(UserPreferences.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => UserPreferences.t;
}

class UserPreferencesRepository {
  const UserPreferencesRepository._();

  final attachRow = const UserPreferencesAttachRowRepository._();

  /// Returns a list of [UserPreferences]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<UserPreferences>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<UserPreferencesTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<UserPreferencesTable>? orderBy,
    _is.OrderByListBuilder<UserPreferencesTable>? orderByList,
    _is.Transaction? transaction,
    UserPreferencesInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<UserPreferences>(
      where: where?.call(UserPreferences.t),
      orderBy: orderBy?.call(UserPreferences.t),
      orderByList: orderByList?.call(UserPreferences.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [UserPreferences]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `UserPreferences.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<UserPreferences>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<UserPreferencesTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<UserPreferencesTable>? orderBy,
    _is.OrderByListBuilder<UserPreferencesTable>? orderByList,
    UserPreferencesInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<UserPreferences>(
      where: where?.call(UserPreferences.t),
      orderBy: orderBy?.call(UserPreferences.t),
      orderByList: orderByList?.call(UserPreferences.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [UserPreferences] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<UserPreferences?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<UserPreferencesTable>? where,
    int? offset,
    _is.OrderByBuilder<UserPreferencesTable>? orderBy,
    _is.OrderByListBuilder<UserPreferencesTable>? orderByList,
    _is.Transaction? transaction,
    UserPreferencesInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<UserPreferences>(
      where: where?.call(UserPreferences.t),
      orderBy: orderBy?.call(UserPreferences.t),
      orderByList: orderByList?.call(UserPreferences.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [UserPreferences] by its [id] or null if no such row exists.
  Future<UserPreferences?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    UserPreferencesInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<UserPreferences>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [UserPreferences]s in the list and returns the inserted rows.
  ///
  /// The returned [UserPreferences]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<UserPreferences>> insert(
    _is.DatabaseSession session,
    List<UserPreferences> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<UserPreferences>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [UserPreferences] and returns the inserted row.
  ///
  /// The returned [UserPreferences] will have its `id` field set.
  Future<UserPreferences> insertRow(
    _is.DatabaseSession session,
    UserPreferences row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<UserPreferences>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [UserPreferences]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [UserPreferences]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<UserPreferences>> upsert(
    _is.DatabaseSession session,
    List<UserPreferences> rows, {
    required _is.ColumnSelections<UserPreferencesTable> conflictColumns,
    _is.ColumnSelections<UserPreferencesTable>? updateColumns,
    _is.WhereExpressionBuilder<UserPreferencesTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<UserPreferences>(
      rows,
      conflictColumns: conflictColumns(UserPreferences.t),
      updateColumns: updateColumns?.call(UserPreferences.t),
      updateWhere: updateWhere?.call(UserPreferences.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [UserPreferences] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [UserPreferences] will have its `id` field set.
  Future<UserPreferences?> upsertRow(
    _is.DatabaseSession session,
    UserPreferences row, {
    required _is.ColumnSelections<UserPreferencesTable> conflictColumns,
    _is.ColumnSelections<UserPreferencesTable>? updateColumns,
    _is.WhereExpressionBuilder<UserPreferencesTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<UserPreferences>(
      row,
      conflictColumns: conflictColumns(UserPreferences.t),
      updateColumns: updateColumns?.call(UserPreferences.t),
      updateWhere: updateWhere?.call(UserPreferences.t),
      transaction: transaction,
    );
  }

  /// Updates all [UserPreferences]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<UserPreferences>> update(
    _is.DatabaseSession session,
    List<UserPreferences> rows, {
    _is.ColumnSelections<UserPreferencesTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<UserPreferences>(
      rows,
      columns: columns?.call(UserPreferences.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [UserPreferences]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<UserPreferences> updateRow(
    _is.DatabaseSession session,
    UserPreferences row, {
    _is.ColumnSelections<UserPreferencesTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<UserPreferences>(
      row,
      columns: columns?.call(UserPreferences.t),
      transaction: transaction,
    );
  }

  /// Updates a single [UserPreferences] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<UserPreferences?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<UserPreferencesUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<UserPreferences>(
      id,
      columnValues: columnValues(UserPreferences.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [UserPreferences]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<UserPreferences>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<UserPreferencesUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<UserPreferencesTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<UserPreferencesTable>? orderBy,
    _is.OrderByListBuilder<UserPreferencesTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<UserPreferences>(
      columnValues: columnValues(UserPreferences.t.updateTable),
      where: where(UserPreferences.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(UserPreferences.t),
      orderByList: orderByList?.call(UserPreferences.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [UserPreferences]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<UserPreferences>> delete(
    _is.DatabaseSession session,
    List<UserPreferences> rows, {
    _is.OrderByBuilder<UserPreferencesTable>? orderBy,
    _is.OrderByListBuilder<UserPreferencesTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<UserPreferences>(
      rows,
      orderBy: orderBy?.call(UserPreferences.t),
      orderByList: orderByList?.call(UserPreferences.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [UserPreferences].
  Future<UserPreferences> deleteRow(
    _is.DatabaseSession session,
    UserPreferences row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<UserPreferences>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<UserPreferences>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<UserPreferencesTable> where,
    _is.OrderByBuilder<UserPreferencesTable>? orderBy,
    _is.OrderByListBuilder<UserPreferencesTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<UserPreferences>(
      where: where(UserPreferences.t),
      orderBy: orderBy?.call(UserPreferences.t),
      orderByList: orderByList?.call(UserPreferences.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<UserPreferencesTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<UserPreferences>(
      where: where?.call(UserPreferences.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [UserPreferences] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<UserPreferencesTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<UserPreferences>(
      where: where(UserPreferences.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class UserPreferencesAttachRowRepository {
  const UserPreferencesAttachRowRepository._();

  /// Creates a relation between the given [UserPreferences] and [AuthUser]
  /// by setting the [UserPreferences]'s foreign key `authUserId` to refer to the [AuthUser].
  Future<void> authUser(
    _is.DatabaseSession session,
    UserPreferences userPreferences,
    _iacs.AuthUser authUser, {
    _is.Transaction? transaction,
  }) async {
    if (userPreferences.id == null) {
      throw ArgumentError.notNull('userPreferences.id');
    }
    if (authUser.id == null) {
      throw ArgumentError.notNull('authUser.id');
    }

    var $userPreferences = userPreferences.copyWith(authUserId: authUser.id);
    await session.db.updateRow<UserPreferences>(
      $userPreferences,
      columns: [UserPreferences.t.authUserId],
      transaction: transaction,
    );
  }
}
