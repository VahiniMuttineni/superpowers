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
import 'package:samanvaya_client/src/protocol/quick_phrases/quick_phrase.dart'
    as _igtkzr7e;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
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
export 'client.dart';

class Protocol extends _isc.SerializationManager
    implements _isc.ProtocolDeserializationProvider {
  Protocol._();

  factory Protocol() => _instance;

  static final Protocol _instance = Protocol._().._registerHostProtocols();

  @override
  _isc.ProtocolDeserialization get deserializationMetadata =>
      _isc.ProtocolDeserialization.cached(
        this,
        types: const [
          _isc.getType<_izw8z7ou.Greeting>,
          _isc.getType<_i9i0ukmg.UserPreferences>,
          _isc.getType<_iv42mxsc.UserPreferencesInput>,
          _isc.getType<_ikiqr47p.UserPreferencesSaveResult>,
          _isc.getType<_iu83bdjf.UserPreferencesValidationException>,
          _isc.getType<_i5khsyvr.QuickPhrase>,
          _isc.getType<_i224ig9j.QuickPhraseApiLimitException>,
          _isc.getType<_i3xf99t5.QuickPhraseApiNotFoundException>,
          _isc.getType<_is48b76r.QuickPhraseApiValidationException>,
          _isc.getType<_idgmnvam.QuickPhraseInput>,
          _isc.getType<_izw8z7ou.Greeting?>,
          _isc.getType<_i9i0ukmg.UserPreferences?>,
          _isc.getType<_iv42mxsc.UserPreferencesInput?>,
          _isc.getType<_ikiqr47p.UserPreferencesSaveResult?>,
          _isc.getType<_iu83bdjf.UserPreferencesValidationException?>,
          _isc.getType<_i5khsyvr.QuickPhrase?>,
          _isc.getType<_i224ig9j.QuickPhraseApiLimitException?>,
          _isc.getType<_i3xf99t5.QuickPhraseApiNotFoundException?>,
          _isc.getType<_is48b76r.QuickPhraseApiValidationException?>,
          _isc.getType<_idgmnvam.QuickPhraseInput?>,
          _isc.getType<List<_igtkzr7e.QuickPhrase>>,
        ],
        modules: const [
          _iaic.Protocol.new,
          _iacc.Protocol.new,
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

  static String? getClassNameFromObjectJson(dynamic data) =>
      _isc.ProtocolDeserialization.readClassName(data);

  @override
  T deserialize<T>(
    dynamic data, [
    Type? t,
  ]) {
    t ??= T;
    final rawDataClassName = _isc.ProtocolDeserialization.readClassName(data);
    final dataClassName = rawDataClassName;
    if (dataClassName != null && dataClassName != getClassNameForType(t)) {
      try {
        return deserializeByClassName({
          'className': dataClassName,
          'data': data,
        });
      } on _isc.DeserializationClassNameNotFoundException catch (_) {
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
    if (t == _isc.getType<_izw8z7ou.Greeting?>()) {
      return (data != null ? _izw8z7ou.Greeting.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i9i0ukmg.UserPreferences?>()) {
      return (data != null ? _i9i0ukmg.UserPreferences.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iv42mxsc.UserPreferencesInput?>()) {
      return (data != null
              ? _iv42mxsc.UserPreferencesInput.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ikiqr47p.UserPreferencesSaveResult?>()) {
      return (data != null
              ? _ikiqr47p.UserPreferencesSaveResult.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_iu83bdjf.UserPreferencesValidationException?>()) {
      return (data != null
              ? _iu83bdjf.UserPreferencesValidationException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i5khsyvr.QuickPhrase?>()) {
      return (data != null ? _i5khsyvr.QuickPhrase.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i224ig9j.QuickPhraseApiLimitException?>()) {
      return (data != null
              ? _i224ig9j.QuickPhraseApiLimitException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i3xf99t5.QuickPhraseApiNotFoundException?>()) {
      return (data != null
              ? _i3xf99t5.QuickPhraseApiNotFoundException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_is48b76r.QuickPhraseApiValidationException?>()) {
      return (data != null
              ? _is48b76r.QuickPhraseApiValidationException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_idgmnvam.QuickPhraseInput?>()) {
      return (data != null ? _idgmnvam.QuickPhraseInput.fromJson(data) : null)
          as T;
    }
    if (t == List<_igtkzr7e.QuickPhrase>) {
      return (data as List)
              .map((e) => deserialize<_igtkzr7e.QuickPhrase>(e))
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
      } on _isc.DeserializationTypeNotFoundException catch (_) {}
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
    className = _iaic.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_idp.$className';
    }
    className = _iacc.Protocol().getClassNameForObject(data);
    if (className != null) {
      return className.contains('.')
          ? className
          : 'serverpod_auth_core.$className';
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
      return _iaic.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(19),
      });
    }
    if (dataClassName.startsWith('serverpod_auth_core.')) {
      return _iacc.Protocol().deserializeByClassName({
        ...data,
        'className': dataClassName.substring(20),
      });
    }
    return super.deserializeByClassName(data);
  }

  void _registerHostProtocols() {
    _iaic.Protocol().registerHostProtocol('samanvaya', this);
    _iacc.Protocol().registerHostProtocol('samanvaya', this);
  }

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
      return _iaic.Protocol().mapRecordToJson(record);
    } catch (_) {}
    try {
      return _iacc.Protocol().mapRecordToJson(record);
    } catch (_) {}
    throw Exception('Unsupported record type ${record.runtimeType}');
  }
}
