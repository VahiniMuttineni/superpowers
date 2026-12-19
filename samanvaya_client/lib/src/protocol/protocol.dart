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
import 'geocoding/geocoding_place.dart' as _igsndpoo;
import 'geocoding/geocoding_rate_limit_exception.dart' as _izww0tt0;
import 'geocoding/geocoding_search_request.dart' as _isz8oo14;
import 'geocoding/geocoding_search_response.dart' as _i7ye8diq;
import 'geocoding/geocoding_unavailable_exception.dart' as _i6ypi4rl;
import 'geocoding/geocoding_validation_exception.dart' as _ilb6jz9b;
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
import 'routing/route_point.dart' as _isqtfus6;
import 'routing/route_request.dart' as _iwiumlaa;
import 'routing/route_response.dart' as _i79m4iod;
import 'routing/route_step.dart' as _iq4rlwz7;
import 'routing/routing_profile.dart' as _imajzwtl;
import 'routing/routing_rate_limit_exception.dart' as _ii26m3qy;
import 'routing/routing_unavailable_exception.dart' as _i1t996in;
import 'routing/routing_validation_exception.dart' as _imcs772r;
export 'geocoding/geocoding_place.dart';
export 'geocoding/geocoding_rate_limit_exception.dart';
export 'geocoding/geocoding_search_request.dart';
export 'geocoding/geocoding_search_response.dart';
export 'geocoding/geocoding_unavailable_exception.dart';
export 'geocoding/geocoding_validation_exception.dart';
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
export 'routing/route_point.dart';
export 'routing/route_request.dart';
export 'routing/route_response.dart';
export 'routing/route_step.dart';
export 'routing/routing_profile.dart';
export 'routing/routing_rate_limit_exception.dart';
export 'routing/routing_unavailable_exception.dart';
export 'routing/routing_validation_exception.dart';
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
          _isc.getType<_igsndpoo.GeocodingPlace>,
          _isc.getType<_izww0tt0.GeocodingRateLimitException>,
          _isc.getType<_isz8oo14.GeocodingSearchRequest>,
          _isc.getType<_i7ye8diq.GeocodingSearchResponse>,
          _isc.getType<_i6ypi4rl.GeocodingUnavailableException>,
          _isc.getType<_ilb6jz9b.GeocodingValidationException>,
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
          _isc.getType<_isqtfus6.RoutePoint>,
          _isc.getType<_iwiumlaa.RouteRequest>,
          _isc.getType<_i79m4iod.RouteResponse>,
          _isc.getType<_iq4rlwz7.RouteStep>,
          _isc.getType<_imajzwtl.RoutingProfile>,
          _isc.getType<_ii26m3qy.RoutingRateLimitException>,
          _isc.getType<_i1t996in.RoutingUnavailableException>,
          _isc.getType<_imcs772r.RoutingValidationException>,
          _isc.getType<_igsndpoo.GeocodingPlace?>,
          _isc.getType<_izww0tt0.GeocodingRateLimitException?>,
          _isc.getType<_isz8oo14.GeocodingSearchRequest?>,
          _isc.getType<_i7ye8diq.GeocodingSearchResponse?>,
          _isc.getType<_i6ypi4rl.GeocodingUnavailableException?>,
          _isc.getType<_ilb6jz9b.GeocodingValidationException?>,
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
          _isc.getType<_isqtfus6.RoutePoint?>,
          _isc.getType<_iwiumlaa.RouteRequest?>,
          _isc.getType<_i79m4iod.RouteResponse?>,
          _isc.getType<_iq4rlwz7.RouteStep?>,
          _isc.getType<_imajzwtl.RoutingProfile?>,
          _isc.getType<_ii26m3qy.RoutingRateLimitException?>,
          _isc.getType<_i1t996in.RoutingUnavailableException?>,
          _isc.getType<_imcs772r.RoutingValidationException?>,
          _isc.getType<List<_igsndpoo.GeocodingPlace>>,
          _isc.getType<List<_isqtfus6.RoutePoint>>,
          _isc.getType<List<_iq4rlwz7.RouteStep>>,
          _isc.getType<List<_igtkzr7e.QuickPhrase>>,
        ],
        modules: const [
          _iaic.Protocol.new,
          _iacc.Protocol.new,
        ],
        classNames: const [
          'GeocodingPlace',
          'GeocodingRateLimitException',
          'GeocodingSearchRequest',
          'GeocodingSearchResponse',
          'GeocodingUnavailableException',
          'GeocodingValidationException',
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
          'RoutePoint',
          'RouteRequest',
          'RouteResponse',
          'RouteStep',
          'RoutingProfile',
          'RoutingRateLimitException',
          'RoutingUnavailableException',
          'RoutingValidationException',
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

    if (t == _igsndpoo.GeocodingPlace) {
      return _igsndpoo.GeocodingPlace.fromJson(data) as T;
    }
    if (t == _izww0tt0.GeocodingRateLimitException) {
      return _izww0tt0.GeocodingRateLimitException.fromJson(data) as T;
    }
    if (t == _isz8oo14.GeocodingSearchRequest) {
      return _isz8oo14.GeocodingSearchRequest.fromJson(data) as T;
    }
    if (t == _i7ye8diq.GeocodingSearchResponse) {
      return _i7ye8diq.GeocodingSearchResponse.fromJson(data) as T;
    }
    if (t == _i6ypi4rl.GeocodingUnavailableException) {
      return _i6ypi4rl.GeocodingUnavailableException.fromJson(data) as T;
    }
    if (t == _ilb6jz9b.GeocodingValidationException) {
      return _ilb6jz9b.GeocodingValidationException.fromJson(data) as T;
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
    if (t == _isqtfus6.RoutePoint) {
      return _isqtfus6.RoutePoint.fromJson(data) as T;
    }
    if (t == _iwiumlaa.RouteRequest) {
      return _iwiumlaa.RouteRequest.fromJson(data) as T;
    }
    if (t == _i79m4iod.RouteResponse) {
      return _i79m4iod.RouteResponse.fromJson(data) as T;
    }
    if (t == _iq4rlwz7.RouteStep) {
      return _iq4rlwz7.RouteStep.fromJson(data) as T;
    }
    if (t == _imajzwtl.RoutingProfile) {
      return _imajzwtl.RoutingProfile.fromJson(data) as T;
    }
    if (t == _ii26m3qy.RoutingRateLimitException) {
      return _ii26m3qy.RoutingRateLimitException.fromJson(data) as T;
    }
    if (t == _i1t996in.RoutingUnavailableException) {
      return _i1t996in.RoutingUnavailableException.fromJson(data) as T;
    }
    if (t == _imcs772r.RoutingValidationException) {
      return _imcs772r.RoutingValidationException.fromJson(data) as T;
    }
    if (t == _isc.getType<_igsndpoo.GeocodingPlace?>()) {
      return (data != null ? _igsndpoo.GeocodingPlace.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_izww0tt0.GeocodingRateLimitException?>()) {
      return (data != null
              ? _izww0tt0.GeocodingRateLimitException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_isz8oo14.GeocodingSearchRequest?>()) {
      return (data != null
              ? _isz8oo14.GeocodingSearchRequest.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i7ye8diq.GeocodingSearchResponse?>()) {
      return (data != null
              ? _i7ye8diq.GeocodingSearchResponse.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i6ypi4rl.GeocodingUnavailableException?>()) {
      return (data != null
              ? _i6ypi4rl.GeocodingUnavailableException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_ilb6jz9b.GeocodingValidationException?>()) {
      return (data != null
              ? _ilb6jz9b.GeocodingValidationException.fromJson(data)
              : null)
          as T;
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
    if (t == _isc.getType<_isqtfus6.RoutePoint?>()) {
      return (data != null ? _isqtfus6.RoutePoint.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_iwiumlaa.RouteRequest?>()) {
      return (data != null ? _iwiumlaa.RouteRequest.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_i79m4iod.RouteResponse?>()) {
      return (data != null ? _i79m4iod.RouteResponse.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_iq4rlwz7.RouteStep?>()) {
      return (data != null ? _iq4rlwz7.RouteStep.fromJson(data) : null) as T;
    }
    if (t == _isc.getType<_imajzwtl.RoutingProfile?>()) {
      return (data != null ? _imajzwtl.RoutingProfile.fromJson(data) : null)
          as T;
    }
    if (t == _isc.getType<_ii26m3qy.RoutingRateLimitException?>()) {
      return (data != null
              ? _ii26m3qy.RoutingRateLimitException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_i1t996in.RoutingUnavailableException?>()) {
      return (data != null
              ? _i1t996in.RoutingUnavailableException.fromJson(data)
              : null)
          as T;
    }
    if (t == _isc.getType<_imcs772r.RoutingValidationException?>()) {
      return (data != null
              ? _imcs772r.RoutingValidationException.fromJson(data)
              : null)
          as T;
    }
    if (t == List<_igsndpoo.GeocodingPlace>) {
      return (data as List)
              .map((e) => deserialize<_igsndpoo.GeocodingPlace>(e))
              .toList()
          as T;
    }
    if (t == List<_isqtfus6.RoutePoint>) {
      return (data as List)
              .map((e) => deserialize<_isqtfus6.RoutePoint>(e))
              .toList()
          as T;
    }
    if (t == List<_iq4rlwz7.RouteStep>) {
      return (data as List)
              .map((e) => deserialize<_iq4rlwz7.RouteStep>(e))
              .toList()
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
      _igsndpoo.GeocodingPlace => 'GeocodingPlace',
      _izww0tt0.GeocodingRateLimitException => 'GeocodingRateLimitException',
      _isz8oo14.GeocodingSearchRequest => 'GeocodingSearchRequest',
      _i7ye8diq.GeocodingSearchResponse => 'GeocodingSearchResponse',
      _i6ypi4rl.GeocodingUnavailableException =>
        'GeocodingUnavailableException',
      _ilb6jz9b.GeocodingValidationException => 'GeocodingValidationException',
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
      _isqtfus6.RoutePoint => 'RoutePoint',
      _iwiumlaa.RouteRequest => 'RouteRequest',
      _i79m4iod.RouteResponse => 'RouteResponse',
      _iq4rlwz7.RouteStep => 'RouteStep',
      _imajzwtl.RoutingProfile => 'RoutingProfile',
      _ii26m3qy.RoutingRateLimitException => 'RoutingRateLimitException',
      _i1t996in.RoutingUnavailableException => 'RoutingUnavailableException',
      _imcs772r.RoutingValidationException => 'RoutingValidationException',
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
      case _igsndpoo.GeocodingPlace():
        return 'GeocodingPlace';
      case _izww0tt0.GeocodingRateLimitException():
        return 'GeocodingRateLimitException';
      case _isz8oo14.GeocodingSearchRequest():
        return 'GeocodingSearchRequest';
      case _i7ye8diq.GeocodingSearchResponse():
        return 'GeocodingSearchResponse';
      case _i6ypi4rl.GeocodingUnavailableException():
        return 'GeocodingUnavailableException';
      case _ilb6jz9b.GeocodingValidationException():
        return 'GeocodingValidationException';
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
      case _isqtfus6.RoutePoint():
        return 'RoutePoint';
      case _iwiumlaa.RouteRequest():
        return 'RouteRequest';
      case _i79m4iod.RouteResponse():
        return 'RouteResponse';
      case _iq4rlwz7.RouteStep():
        return 'RouteStep';
      case _imajzwtl.RoutingProfile():
        return 'RoutingProfile';
      case _ii26m3qy.RoutingRateLimitException():
        return 'RoutingRateLimitException';
      case _i1t996in.RoutingUnavailableException():
        return 'RoutingUnavailableException';
      case _imcs772r.RoutingValidationException():
        return 'RoutingValidationException';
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
    if (dataClassName == 'GeocodingPlace') {
      return deserialize<_igsndpoo.GeocodingPlace>(data['data']);
    }
    if (dataClassName == 'GeocodingRateLimitException') {
      return deserialize<_izww0tt0.GeocodingRateLimitException>(data['data']);
    }
    if (dataClassName == 'GeocodingSearchRequest') {
      return deserialize<_isz8oo14.GeocodingSearchRequest>(data['data']);
    }
    if (dataClassName == 'GeocodingSearchResponse') {
      return deserialize<_i7ye8diq.GeocodingSearchResponse>(data['data']);
    }
    if (dataClassName == 'GeocodingUnavailableException') {
      return deserialize<_i6ypi4rl.GeocodingUnavailableException>(data['data']);
    }
    if (dataClassName == 'GeocodingValidationException') {
      return deserialize<_ilb6jz9b.GeocodingValidationException>(data['data']);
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
    if (dataClassName == 'RoutePoint') {
      return deserialize<_isqtfus6.RoutePoint>(data['data']);
    }
    if (dataClassName == 'RouteRequest') {
      return deserialize<_iwiumlaa.RouteRequest>(data['data']);
    }
    if (dataClassName == 'RouteResponse') {
      return deserialize<_i79m4iod.RouteResponse>(data['data']);
    }
    if (dataClassName == 'RouteStep') {
      return deserialize<_iq4rlwz7.RouteStep>(data['data']);
    }
    if (dataClassName == 'RoutingProfile') {
      return deserialize<_imajzwtl.RoutingProfile>(data['data']);
    }
    if (dataClassName == 'RoutingRateLimitException') {
      return deserialize<_ii26m3qy.RoutingRateLimitException>(data['data']);
    }
    if (dataClassName == 'RoutingUnavailableException') {
      return deserialize<_i1t996in.RoutingUnavailableException>(data['data']);
    }
    if (dataClassName == 'RoutingValidationException') {
      return deserialize<_imcs772r.RoutingValidationException>(data['data']);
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
