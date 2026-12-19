/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_type_check

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:samanvaya_server/src/generated/quick_phrases/quick_phrase.dart'
    as _iffcrbtr;
import 'package:serverpod/protocol.dart' as _isp;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_core_server/serverpod_auth_core_server.dart'
    as _iacs;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;
import 'greetings/greeting.dart' as _izw8z7ou;
import 'preferences/user_preferences.dart' as _i9i0ukmg;
import 'preferences/user_preferences_input.dart' as _iv42mxsc;
import 'preferences/user_preferences_save_result.dart' as _ikiqr47p;
import 'preferences/user_preferences_validation_exception.dart' as _iu83bdjf;
import 'quick_phrases/quick_phrase.dart' as _i5khsyvr;
import 'quick_phrases/quick_phrase_api_limit_exception.dart' as _i224ig9j;
import 'quick_phrases/quick_phrase_api_not_found_exception.dart' as _i3xf99t5;
import 'quick_phrases/quick_phrase_api_validation_exception.dart' as _is48b76r;
import 'quick_phrases/quick_phrase_input.dart' as _idgmnvam;
export 'greetings/greeting.dart';
export 'preferences/user_preferences.dart';
export 'preferences/user_preferences_input.dart';
export 'preferences/user_preferences_save_result.dart';
export 'preferences/user_preferences_validation_exception.dart';
export 'quick_phrases/quick_phrase.dart';
export 'quick_phrases/quick_phrase_api_limit_exception.dart';
export 'quick_phrases/quick_phrase_api_not_found_exception.dart';
export 'quick_phrases/quick_phrase_api_validation_exception.dart';
export 'quick_phrases/quick_phrase_input.dart';

class Protocol extends _is.DatabaseSerializationManager
    implements _is.DatabaseProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _is.ProtocolDeserialization get deserializationMetadata =>
      _is.ProtocolDeserialization.cached(
        this,
        types: const [
          _is.getType<_izw8z7ou.Greeting>,
          _is.getType<_i9i0ukmg.UserPreferences>,
          _is.getType<_iv42mxsc.UserPreferencesInput>,
          _is.getType<_ikiqr47p.UserPreferencesSaveResult>,
          _is.getType<_iu83bdjf.UserPreferencesValidationException>,
          _is.getType<_i5khsyvr.QuickPhrase>,
          _is.getType<_i224ig9j.QuickPhraseApiLimitException>,
          _is.getType<_i3xf99t5.QuickPhraseApiNotFoundException>,
          _is.getType<_is48b76r.QuickPhraseApiValidationException>,
          _is.getType<_idgmnvam.QuickPhraseInput>,
          _is.getType<_izw8z7ou.Greeting?>,
          _is.getType<_i9i0ukmg.UserPreferences?>,
          _is.getType<_iv42mxsc.UserPreferencesInput?>,
          _is.getType<_ikiqr47p.UserPreferencesSaveResult?>,
          _is.getType<_iu83bdjf.UserPreferencesValidationException?>,
          _is.getType<_i5khsyvr.QuickPhrase?>,
          _is.getType<_i224ig9j.QuickPhraseApiLimitException?>,
          _is.getType<_i3xf99t5.QuickPhraseApiNotFoundException?>,
          _is.getType<_is48b76r.QuickPhraseApiValidationException?>,
          _is.getType<_idgmnvam.QuickPhraseInput?>,
          _is.getType<List<_iffcrbtr.QuickPhrase>>,
        ],
        modules: const [
          _iais.Protocol.new,
          _iacs.Protocol.new,
          _isp.Protocol.new,
        ],
        classNames: const [
          'Greeting',
          'UserPreferences',
          'UserPreferencesInput',
          'UserPreferencesSaveResult',
          'UserPreferencesValidationException',
          'QuickPhrase',
          'QuickPhraseApiLimitException',
          'QuickPhraseApiNotFoundException',
          'QuickPhraseApiValidationException',
          'QuickPhraseInput',
        ],
      );

  static List<_isp.TableDefinition> get targetTableDefinitions => [
    ..._ownTableDefinitions,
    ..._iais.Protocol().getOwnTableDefinitions(),
    ..._iacs.Protocol().getOwnTableDefinitions(),
    ..._isp.Protocol.targetTableDefinitions,
  ];

  static List<_isp.TableDefinition> get _ownTableDefinitions => [
    _isp.TableDefinition(
      name: 'quick_phrase',
      dartName: 'QuickPhrase',
      schema: 'public',
      module: 'samanvaya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'label',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'phraseText',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
        ),
        _isp.ColumnDefinition(
          name: 'category',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'general\'',
        ),
        _isp.ColumnDefinition(
          name: 'locale',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'en\'',
        ),
        _isp.ColumnDefinition(
          name: 'sortOrder',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '0',
        ),
        _isp.ColumnDefinition(
          name: 'isFavorite',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'quick_phrase_fk_0',
          columns: ['authUserId'],
          referenceTable: 'serverpod_auth_core_user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'quick_phrase_auth_user_sort_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'sortOrder',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
        _isp.IndexDefinition(
          indexName: 'quick_phrase_auth_user_category_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'category',
            ),
          ],
          type: 'btree',
          isUnique: false,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
    _isp.TableDefinition(
      name: 'user_preferences',
      dartName: 'UserPreferences',
      schema: 'public',
      module: 'samanvaya',
      columns: [
        _isp.ColumnDefinition(
          name: 'id',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int?',
          columnDefault: 'serial',
        ),
        _isp.ColumnDefinition(
          name: 'authUserId',
          columnType: _isp.ColumnType.uuid,
          isNullable: false,
          dartType: 'UuidValue',
        ),
        _isp.ColumnDefinition(
          name: 'preferredLanguage',
          columnType: _isp.ColumnType.text,
          isNullable: false,
          dartType: 'String',
          columnDefault: '\'en\'',
        ),
        _isp.ColumnDefinition(
          name: 'voiceLocale',
          columnType: _isp.ColumnType.text,
          isNullable: true,
          dartType: 'String?',
        ),
        _isp.ColumnDefinition(
          name: 'textScale',
          columnType: _isp.ColumnType.doublePrecision,
          isNullable: false,
          dartType: 'double',
          columnDefault: '1.0',
        ),
        _isp.ColumnDefinition(
          name: 'highContrast',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'reduceMotion',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'sensoryFriendlyMode',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'simplifiedLayout',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'false',
        ),
        _isp.ColumnDefinition(
          name: 'captionsEnabled',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'true',
        ),
        _isp.ColumnDefinition(
          name: 'audioAlertsEnabled',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'true',
        ),
        _isp.ColumnDefinition(
          name: 'hapticAlertsEnabled',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'true',
        ),
        _isp.ColumnDefinition(
          name: 'visualAlertsEnabled',
          columnType: _isp.ColumnType.boolean,
          isNullable: false,
          dartType: 'bool',
          columnDefault: 'true',
        ),
        _isp.ColumnDefinition(
          name: 'version',
          columnType: _isp.ColumnType.bigint,
          isNullable: false,
          dartType: 'int',
          columnDefault: '1',
        ),
        _isp.ColumnDefinition(
          name: 'createdAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
        _isp.ColumnDefinition(
          name: 'updatedAt',
          columnType: _isp.ColumnType.timestampWithoutTimeZone,
          isNullable: false,
          dartType: 'DateTime',
          columnDefault: 'now',
        ),
      ],
      foreignKeys: [
        _isp.ForeignKeyDefinition(
          constraintName: 'user_preferences_fk_0',
          columns: ['authUserId'],
          referenceTable: 'serverpod_auth_core_user',
          referenceTableSchema: 'public',
          referenceColumns: ['id'],
          onUpdate: _isp.ForeignKeyAction.noAction,
          onDelete: _isp.ForeignKeyAction.cascade,
          matchType: null,
        ),
      ],
      indexes: [
        _isp.IndexDefinition(
          indexName: 'user_preferences_auth_user_id_unique_idx',
          tableSpace: null,
          elements: [
            _isp.IndexElementDefinition(
              type: _isp.IndexElementDefinitionType.column,
              definition: 'authUserId',
            ),
          ],
          type: 'btree',
          isUnique: true,
          isPrimary: false,
        ),
      ],
      managed: true,
    ),
  ];

  static String? getClassNameFromObjectJson(dynamic data) =>
      _is.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _is.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _is.DeserializationClassNameNotFoundException catch (_) {
        // If the className is not recognized (e.g., older client receiving
        // data with a new subtype), fall back to deserializing without the
        // className, using the expected type T.
      }
    }

    if (t == _izw8z7ou.Greeting) {
      return _izw8z7ou.Greeting.fromJson(data) as T;
    }
    if (t == _i9i0ukmg.UserPreferences) {
      return _i9i0ukmg.UserPreferences.fromJson(data) as T;
    }
    if (t == _iv42mxsc.UserPreferencesInput) {
      return _iv42mxsc.UserPreferencesInput.fromJson(data) as T;
    }
    if (t == _ikiqr47p.UserPreferencesSaveResult) {
      return _ikiqr47p.UserPreferencesSaveResult.fromJson(data) as T;
    }
    if (t == _iu83bdjf.UserPreferencesValidationException) {
      return _iu83bdjf.UserPreferencesValidationException.fromJson(data) as T;
    }
    if (t == _i5khsyvr.QuickPhrase) {
      return _i5khsyvr.QuickPhrase.fromJson(data) as T;
    }
    if (t == _i224ig9j.QuickPhraseApiLimitException) {
      return _i224ig9j.QuickPhraseApiLimitException.fromJson(data) as T;
    }
    if (t == _i3xf99t5.QuickPhraseApiNotFoundException) {
      return _i3xf99t5.QuickPhraseApiNotFoundException.fromJson(data) as T;
    }
    if (t == _is48b76r.QuickPhraseApiValidationException) {
      return _is48b76r.QuickPhraseApiValidationException.fromJson(data) as T;
    }
    if (t == _idgmnvam.QuickPhraseInput) {
      return _idgmnvam.QuickPhraseInput.fromJson(data) as T;
    }
    if (t == _is.getType<_izw8z7ou.Greeting?>()) {
      return (data != null ? _izw8z7ou.Greeting.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i9i0ukmg.UserPreferences?>()) {
      return (data != null ? _i9i0ukmg.UserPreferences.fromJson(data) : null)
          as T;
    }
    if (t == _is.getType<_iv42mxsc.UserPreferencesInput?>()) {
      return (data != null
              ? _iv42mxsc.UserPreferencesInput.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_ikiqr47p.UserPreferencesSaveResult?>()) {
      return (data != null
              ? _ikiqr47p.UserPreferencesSaveResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_iu83bdjf.UserPreferencesValidationException?>()) {
      return (data != null
              ? _iu83bdjf.UserPreferencesValidationException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i5khsyvr.QuickPhrase?>()) {
      return (data != null ? _i5khsyvr.QuickPhrase.fromJson(data) : null) as T;
    }
    if (t == _is.getType<_i224ig9j.QuickPhraseApiLimitException?>()) {
      return (data != null
              ? _i224ig9j.QuickPhraseApiLimitException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_i3xf99t5.QuickPhraseApiNotFoundException?>()) {
      return (data != null
              ? _i3xf99t5.QuickPhraseApiNotFoundException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_is48b76r.QuickPhraseApiValidationException?>()) {
      return (data != null
              ? _is48b76r.QuickPhraseApiValidationException.fromJson(data)
              : null)
          as T;
    }
    if (t == _is.getType<_idgmnvam.QuickPhraseInput?>()) {
      return (data != null ? _idgmnvam.QuickPhraseInput.fromJson(data) : null)
          as T;
    }
    if (t == List<_iffcrbtr.QuickPhrase>) {
      return (data as List)
              .map((e) => deserialize<_iffcrbtr.QuickPhrase>(e))
              .toList()
          as T;
    }
    final modules = deserializationMetadata.modulesForDeserialization(
      t,
      className: rawDataClassName,
    );
    for (final module in modules) {
      try {
        return module.deserialize<T>(data, t);
      } on _is.DeserializationTypeNotFoundException catch (_) {}
    }

    return super.deserialize<T>(data, t);
  }

  static String? getClassNameForType(Type type) {
    return switch (type) {
      _izw8z7ou.Greeting => 'Greeting',
      _i9i0ukmg.UserPreferences => 'UserPreferences',
      _iv42mxsc.UserPreferencesInput => 'UserPreferencesInput',
      _ikiqr47p.UserPreferencesSaveResult => 'UserPreferencesSaveResult',
      _iu83bdjf.UserPreferencesValidationException =>
        'UserPreferencesValidationException',
      _i5khsyvr.QuickPhrase => 'QuickPhrase',
      _i224ig9j.QuickPhraseApiLimitException => 'QuickPhraseApiLimitException',
      _i3xf99t5.QuickPhraseApiNotFoundException =>
        'QuickPhraseApiNotFoundException',
      _is48b76r.QuickPhraseApiValidationException =>
        'QuickPhraseApiValidationException',
      _idgmnvam.QuickPhraseInput => 'QuickPhraseInput',
      _ => null,
    };
  }

  @override
  String? getClassNameForObject(Object? data) {
    String? className = super.getClassNameForObject(data);
    if (className != null) return className;

    if (data is Map<String, dynamic> && data['__className__'] is String) {
      return (data['__className__'] as String).replaceFirst('samanvaya.', '');
    }

    switch (data) {
      case _izw8z7ou.Greeting():
        return 'Greeting';
      case _i9i0ukmg.UserPreferences():
        return 'UserPreferences';
      case _iv42mxsc.UserPreferencesInput():
        return 'UserPreferencesInput';
      case _ikiqr47p.UserPreferencesSaveResult():
        return 'UserPreferencesSaveResult';
      case _iu83bdjf.UserPreferencesValidationException():
        return 'UserPreferencesValidationException';
      case _i5khsyvr.QuickPhrase():
        return 'QuickPhrase';
      case _i224ig9j.QuickPhraseApiLimitException():
        return 'QuickPhraseApiLimitException';
      case _i3xf99t5.QuickPhraseApiNotFoundException():
        return 'QuickPhraseApiNotFoundException';
      case _is48b76r.QuickPhraseApiValidationException():
        return 'QuickPhraseApiValidationException';
      case _idgmnvam.QuickPhraseInput():
        return 'QuickPhraseInput';
    }
    className = _iais.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacs.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
    }
    className = _isp.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.') ? className : 'serverpod.$className';
    }
    return null;
  }

  @override
  dynamic deserializeByClassName(Map<String, dynamic> data) {
    var dataClassName = data['className'];
    if (dataClassName is! String) {
      return super.deserializeByClassName(data);
    }
    if (dataClassName == 'Greeting') {
      return deserialize<_izw8z7ou.Greeting>(data['data']);
    }
    if (dataClassName == 'UserPreferences') {
      return deserialize<_i9i0ukmg.UserPreferences>(data['data']);
    }
    if (dataClassName == 'UserPreferencesInput') {
      return deserialize<_iv42mxsc.UserPreferencesInput>(data['data']);
    }
    if (dataClassName == 'UserPreferencesSaveResult') {
      return deserialize<_ikiqr47p.UserPreferencesSaveResult>(data['data']);
    }
    if (dataClassName == 'UserPreferencesValidationException') {
      return deserialize<_iu83bdjf.UserPreferencesValidationException>(
        data['data'],
      );
    }
    if (dataClassName == 'QuickPhrase') {
      return deserialize<_i5khsyvr.QuickPhrase>(data['data']);
    }
    if (dataClassName == 'QuickPhraseApiLimitException') {
      return deserialize<_i224ig9j.QuickPhraseApiLimitException>(data['data']);
    }
    if (dataClassName == 'QuickPhraseApiNotFoundException') {
      return deserialize<_i3xf99t5.QuickPhraseApiNotFoundException>(
        data['data'],
      );
    }
    if (dataClassName == 'QuickPhraseApiValidationException') {
      return deserialize<_is48b76r.QuickPhraseApiValidationException>(
        data['data'],
      );
    }
    if (dataClassName == 'QuickPhraseInput') {
      return deserialize<_idgmnvam.QuickPhraseInput>(data['data']);
    }
    if (dataClassName.startsWith('serverpod_auth_idp.')) {
      return _iais.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacs.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    if (dataClassName.startsWith('serverpod.')) {
      return _isp.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(10),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iais.Protocol().registerHostProtocol('samanvaya', this);
    _iacs.Protocol().registerHostProtocol('samanvaya', this);
  }

  @override
  _is.Table? getTableForType(Type t) {
    {
      var table = _iais.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _iacs.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    {
      var table = _isp.Protocol().getTableForType(t);
      if (table != null) {
        return table;
      }
    }
    switch (t) {
      case _i9i0ukmg.UserPreferences:
        return _i9i0ukmg.UserPreferences.t;
      case _i5khsyvr.QuickPhrase:
        return _i5khsyvr.QuickPhrase.t;
    }
    return null;
  }

  @override
  List<_isp.TableDefinition> getTargetTableDefinitions() =>
      targetTableDefinitions;

  @override
  List<_isp.TableDefinition> getOwnTableDefinitions() => _ownTableDefinitions;

  @override
  String getModuleName() => 'samanvaya';

  /// Maps any `Record`s known to this [Protocol] to their JSON representation
  ///
  /// Throws in case the record type is not known.
  ///
  /// This method will return `null` (only) for `null` inputs.
  Map<String, dynamic>? mapRecordToJson(Record? record) {
    if (record == null) {
      return null;
    }
    try {
      return _iais.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacs.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
