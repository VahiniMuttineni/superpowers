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

/// Saved AAC quick-communication phrase owned by an authenticated user.
abstract class QuickPhrase
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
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
    required _is.UuidValue authUserId,
    _iacs.AuthUser? authUser,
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
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      authUser: jsonSerialization['authUser'] == null
          ? null
          : _ipkybqm8.Protocol().deserialize<_iacs.AuthUser>(
              jsonSerialization['authUser'],
            ),
      label: jsonSerialization['label'] as String,
      phraseText: jsonSerialization['phraseText'] as String,
      category: jsonSerialization['category'] as String?,
      locale: jsonSerialization['locale'] as String?,
      sortOrder: jsonSerialization['sortOrder'] as int?,
      isFavorite: jsonSerialization['isFavorite'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(jsonSerialization['isFavorite']),
      createdAt: jsonSerialization['createdAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['createdAt']),
      updatedAt: jsonSerialization['updatedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['updatedAt']),
    );
  }

  static final t = QuickPhraseTable();

  static const db = QuickPhraseRepository._();

  @override
  int? id;

  _is.UuidValue authUserId;

  /// Owning authenticated user (generates non-null UUID foreign key authUserId).
  _iacs.AuthUser? authUser;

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

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [QuickPhrase]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  QuickPhrase copyWith({
    int? id,
    _is.UuidValue? authUserId,
    _iacs.AuthUser? authUser = const _UndefinedQuickPhrase$authUser(),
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

  static QuickPhraseInclude include({_iacs.AuthUserInclude? authUser}) {
    return QuickPhraseInclude._(authUser: authUser);
  }

  static QuickPhraseIncludeList includeList({
    _is.WhereExpressionBuilder<QuickPhraseTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<QuickPhraseTable>? orderBy,
    _is.OrderByListBuilder<QuickPhraseTable>? orderByList,
    QuickPhraseInclude? include,
  }) {
    return QuickPhraseIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(QuickPhrase.t),
      orderByList: orderByList?.call(QuickPhrase.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedQuickPhrase$authUser extends _is.UndefinedSentinel
    implements _iacs.AuthUser {
  const _UndefinedQuickPhrase$authUser();
}

class _QuickPhraseImpl extends QuickPhrase {
  _QuickPhraseImpl({
    int? id,
    required _is.UuidValue authUserId,
    _iacs.AuthUser? authUser,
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
  @_is.useResult
  @override
  QuickPhrase copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    _iacs.AuthUser? authUser = const _UndefinedQuickPhrase$authUser(),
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
      authUser: authUser is _is.UndefinedSentinel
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

class QuickPhraseUpdateTable extends _is.UpdateTable<QuickPhraseTable> {
  QuickPhraseUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> label(String value) => _is.ColumnValue(
    table.label,
    value,
  );

  _is.ColumnValue<String, String> phraseText(String value) => _is.ColumnValue(
    table.phraseText,
    value,
  );

  _is.ColumnValue<String, String> category(String value) => _is.ColumnValue(
    table.category,
    value,
  );

  _is.ColumnValue<String, String> locale(String value) => _is.ColumnValue(
    table.locale,
    value,
  );

  _is.ColumnValue<int, int> sortOrder(int value) => _is.ColumnValue(
    table.sortOrder,
    value,
  );

  _is.ColumnValue<bool, bool> isFavorite(bool value) => _is.ColumnValue(
    table.isFavorite,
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

class QuickPhraseTable extends _is.Table<int?> {
  QuickPhraseTable({super.tableRelation}) : super(tableName: 'quick_phrase') {
    updateTable = QuickPhraseUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    label = _is.ColumnString(
      'label',
      this,
    );
    phraseText = _is.ColumnString(
      'phraseText',
      this,
    );
    category = _is.ColumnString(
      'category',
      this,
      hasDefault: true,
    );
    locale = _is.ColumnString(
      'locale',
      this,
      hasDefault: true,
    );
    sortOrder = _is.ColumnInt(
      'sortOrder',
      this,
      hasDefault: true,
    );
    isFavorite = _is.ColumnBool(
      'isFavorite',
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

  late final QuickPhraseUpdateTable updateTable;

  late final _is.ColumnUuid authUserId;

  /// Owning authenticated user (generates non-null UUID foreign key authUserId).
  _iacs.AuthUserTable? _authUser;

  /// Short button label (validated server-side to 1 - 60 characters).
  late final _is.ColumnString label;

  /// Full phrase text to speak or display (validated server-side to 1 - 300 characters).
  late final _is.ColumnString phraseText;

  /// Lowercase category slug (default 'general').
  late final _is.ColumnString category;

  /// Phrase BCP-47 locale tag (default 'en').
  late final _is.ColumnString locale;

  /// Explicit display order index (>= 0).
  late final _is.ColumnInt sortOrder;

  /// Marks phrases pinned ahead of standard sort order.
  late final _is.ColumnBool isFavorite;

  /// Record creation timestamp (UTC, set on insert).
  late final _is.ColumnDateTime createdAt;

  /// Last update timestamp (UTC, refreshed server-side on every write).
  late final _is.ColumnDateTime updatedAt;

  _iacs.AuthUserTable get authUser {
    if (_authUser != null) return _authUser!;
    _authUser = _is.createRelationTable(
      relationFieldName: 'authUser',
      field: QuickPhrase.t.authUserId,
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
    label,
    phraseText,
    category,
    locale,
    sortOrder,
    isFavorite,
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

class QuickPhraseInclude extends _is.IncludeObject {
  QuickPhraseInclude._({_iacs.AuthUserInclude? authUser}) {
    _authUser = authUser;
  }

  _iacs.AuthUserInclude? _authUser;

  @override
  Map<String, _is.Include?> get includes => {'authUser': _authUser};

  @override
  _is.Table<int?> get table => QuickPhrase.t;
}

class QuickPhraseIncludeList extends _is.IncludeList {
  QuickPhraseIncludeList._({
    _is.WhereExpressionBuilder<QuickPhraseTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(QuickPhrase.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => QuickPhrase.t;
}

class QuickPhraseRepository {
  const QuickPhraseRepository._();

  final attachRow = const QuickPhraseAttachRowRepository._();

  /// Returns a list of [QuickPhrase]s matching the given query parameters.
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
  Future<List<QuickPhrase>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<QuickPhraseTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<QuickPhraseTable>? orderBy,
    _is.OrderByListBuilder<QuickPhraseTable>? orderByList,
    _is.Transaction? transaction,
    QuickPhraseInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<QuickPhrase>(
      where: where?.call(QuickPhrase.t),
      orderBy: orderBy?.call(QuickPhrase.t),
      orderByList: orderByList?.call(QuickPhrase.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [QuickPhrase]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `QuickPhrase.t`.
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
  _ida.Stream<List<QuickPhrase>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<QuickPhraseTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<QuickPhraseTable>? orderBy,
    _is.OrderByListBuilder<QuickPhraseTable>? orderByList,
    QuickPhraseInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<QuickPhrase>(
      where: where?.call(QuickPhrase.t),
      orderBy: orderBy?.call(QuickPhrase.t),
      orderByList: orderByList?.call(QuickPhrase.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [QuickPhrase] matching the given query parameters.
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
  Future<QuickPhrase?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<QuickPhraseTable>? where,
    int? offset,
    _is.OrderByBuilder<QuickPhraseTable>? orderBy,
    _is.OrderByListBuilder<QuickPhraseTable>? orderByList,
    _is.Transaction? transaction,
    QuickPhraseInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<QuickPhrase>(
      where: where?.call(QuickPhrase.t),
      orderBy: orderBy?.call(QuickPhrase.t),
      orderByList: orderByList?.call(QuickPhrase.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [QuickPhrase] by its [id] or null if no such row exists.
  Future<QuickPhrase?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    QuickPhraseInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<QuickPhrase>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [QuickPhrase]s in the list and returns the inserted rows.
  ///
  /// The returned [QuickPhrase]s will have their `id` fields set.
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
  Future<List<QuickPhrase>> insert(
    _is.DatabaseSession session,
    List<QuickPhrase> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<QuickPhrase>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [QuickPhrase] and returns the inserted row.
  ///
  /// The returned [QuickPhrase] will have its `id` field set.
  Future<QuickPhrase> insertRow(
    _is.DatabaseSession session,
    QuickPhrase row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<QuickPhrase>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [QuickPhrase]s in the list and returns the resulting rows.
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
  /// The returned [QuickPhrase]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<QuickPhrase>> upsert(
    _is.DatabaseSession session,
    List<QuickPhrase> rows, {
    required _is.ColumnSelections<QuickPhraseTable> conflictColumns,
    _is.ColumnSelections<QuickPhraseTable>? updateColumns,
    _is.WhereExpressionBuilder<QuickPhraseTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<QuickPhrase>(
      rows,
      conflictColumns: conflictColumns(QuickPhrase.t),
      updateColumns: updateColumns?.call(QuickPhrase.t),
      updateWhere: updateWhere?.call(QuickPhrase.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [QuickPhrase] and returns the resulting row.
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
  /// The returned [QuickPhrase] will have its `id` field set.
  Future<QuickPhrase?> upsertRow(
    _is.DatabaseSession session,
    QuickPhrase row, {
    required _is.ColumnSelections<QuickPhraseTable> conflictColumns,
    _is.ColumnSelections<QuickPhraseTable>? updateColumns,
    _is.WhereExpressionBuilder<QuickPhraseTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<QuickPhrase>(
      row,
      conflictColumns: conflictColumns(QuickPhrase.t),
      updateColumns: updateColumns?.call(QuickPhrase.t),
      updateWhere: updateWhere?.call(QuickPhrase.t),
      transaction: transaction,
    );
  }

  /// Updates all [QuickPhrase]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<QuickPhrase>> update(
    _is.DatabaseSession session,
    List<QuickPhrase> rows, {
    _is.ColumnSelections<QuickPhraseTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<QuickPhrase>(
      rows,
      columns: columns?.call(QuickPhrase.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [QuickPhrase]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<QuickPhrase> updateRow(
    _is.DatabaseSession session,
    QuickPhrase row, {
    _is.ColumnSelections<QuickPhraseTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<QuickPhrase>(
      row,
      columns: columns?.call(QuickPhrase.t),
      transaction: transaction,
    );
  }

  /// Updates a single [QuickPhrase] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<QuickPhrase?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<QuickPhraseUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<QuickPhrase>(
      id,
      columnValues: columnValues(QuickPhrase.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [QuickPhrase]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<QuickPhrase>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<QuickPhraseUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<QuickPhraseTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<QuickPhraseTable>? orderBy,
    _is.OrderByListBuilder<QuickPhraseTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<QuickPhrase>(
      columnValues: columnValues(QuickPhrase.t.updateTable),
      where: where(QuickPhrase.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(QuickPhrase.t),
      orderByList: orderByList?.call(QuickPhrase.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [QuickPhrase]s in the list and returns the deleted rows.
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
  Future<List<QuickPhrase>> delete(
    _is.DatabaseSession session,
    List<QuickPhrase> rows, {
    _is.OrderByBuilder<QuickPhraseTable>? orderBy,
    _is.OrderByListBuilder<QuickPhraseTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<QuickPhrase>(
      rows,
      orderBy: orderBy?.call(QuickPhrase.t),
      orderByList: orderByList?.call(QuickPhrase.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [QuickPhrase].
  Future<QuickPhrase> deleteRow(
    _is.DatabaseSession session,
    QuickPhrase row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<QuickPhrase>(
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
  Future<List<QuickPhrase>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<QuickPhraseTable> where,
    _is.OrderByBuilder<QuickPhraseTable>? orderBy,
    _is.OrderByListBuilder<QuickPhraseTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<QuickPhrase>(
      where: where(QuickPhrase.t),
      orderBy: orderBy?.call(QuickPhrase.t),
      orderByList: orderByList?.call(QuickPhrase.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<QuickPhraseTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<QuickPhrase>(
      where: where?.call(QuickPhrase.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [QuickPhrase] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<QuickPhraseTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<QuickPhrase>(
      where: where(QuickPhrase.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class QuickPhraseAttachRowRepository {
  const QuickPhraseAttachRowRepository._();

  /// Creates a relation between the given [QuickPhrase] and [AuthUser]
  /// by setting the [QuickPhrase]'s foreign key `authUserId` to refer to the [AuthUser].
  Future<void> authUser(
    _is.DatabaseSession session,
    QuickPhrase quickPhrase,
    _iacs.AuthUser authUser, {
    _is.Transaction? transaction,
  }) async {
    if (quickPhrase.id == null) {
      throw ArgumentError.notNull('quickPhrase.id');
    }
    if (authUser.id == null) {
      throw ArgumentError.notNull('authUser.id');
    }

    var $quickPhrase = quickPhrase.copyWith(authUserId: authUser.id);
    await session.db.updateRow<QuickPhrase>(
      $quickPhrase,
      columns: [QuickPhrase.t.authUserId],
      transaction: transaction,
    );
  }
}
