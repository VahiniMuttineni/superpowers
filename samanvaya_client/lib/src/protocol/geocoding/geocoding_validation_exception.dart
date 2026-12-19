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

/// Serializable validation error raised by GeocodingEndpoint.
abstract class GeocodingValidationException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  GeocodingValidationException._({
    required this.field,
    required this.message,
  });

  factory GeocodingValidationException({
    required String field,
    required String message,
  }) = _GeocodingValidationExceptionImpl;

  factory GeocodingValidationException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return GeocodingValidationException(
      field: jsonSerialization['field'] as String,
      message: jsonSerialization['message'] as String,
    );
  }

  /// Invalid field name (never contains raw search text or coordinates).
  String field;

  /// Safe, user-facing explanation.
  String message;

  /// Returns a shallow copy of this [GeocodingValidationException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GeocodingValidationException copyWith({
    String? field,
    String? message,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GeocodingValidationException',
      'field': field,
      'message': message,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GeocodingValidationException',
      'field': field,
      'message': message,
    };
  }

  @override
  String toString() {
    return 'GeocodingValidationException(field: $field, message: $message)';
  }
}

class _GeocodingValidationExceptionImpl extends GeocodingValidationException {
  _GeocodingValidationExceptionImpl({
    required String field,
    required String message,
  }) : super._(
         field: field,
         message: message,
       );

  /// Returns a shallow copy of this [GeocodingValidationException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GeocodingValidationException copyWith({
    String? field,
    String? message,
  }) {
    return GeocodingValidationException(
      field: field ?? this.field,
      message: message ?? this.message,
    );
  }
}
