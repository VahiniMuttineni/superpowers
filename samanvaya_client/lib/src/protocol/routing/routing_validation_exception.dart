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

/// Serializable validation error raised by RoutingEndpoint.
abstract class RoutingValidationException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  RoutingValidationException._({
    required this.field,
    required this.message,
  });

  factory RoutingValidationException({
    required String field,
    required String message,
  }) = _RoutingValidationExceptionImpl;

  factory RoutingValidationException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return RoutingValidationException(
      field: jsonSerialization['field'] as String,
      message: jsonSerialization['message'] as String,
    );
  }

  /// Name of the invalid field (never contains raw coordinate values).
  String field;

  /// Safe, user-facing validation message.
  String message;

  /// Returns a shallow copy of this [RoutingValidationException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoutingValidationException copyWith({
    String? field,
    String? message,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoutingValidationException',
      'field': field,
      'message': message,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoutingValidationException',
      'field': field,
      'message': message,
    };
  }

  @override
  String toString() {
    return 'RoutingValidationException(field: $field, message: $message)';
  }
}

class _RoutingValidationExceptionImpl extends RoutingValidationException {
  _RoutingValidationExceptionImpl({
    required String field,
    required String message,
  }) : super._(
         field: field,
         message: message,
       );

  /// Returns a shallow copy of this [RoutingValidationException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoutingValidationException copyWith({
    String? field,
    String? message,
  }) {
    return RoutingValidationException(
      field: field ?? this.field,
      message: message ?? this.message,
    );
  }
}
