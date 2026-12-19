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

/// Serializable validation error raised by QuickPhraseEndpoint.
abstract class QuickPhraseApiValidationException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  QuickPhraseApiValidationException._({
    required this.field,
    required this.message,
  });

  factory QuickPhraseApiValidationException({
    required String field,
    required String message,
  }) = _QuickPhraseApiValidationExceptionImpl;

  factory QuickPhraseApiValidationException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return QuickPhraseApiValidationException(
      field: jsonSerialization['field'] as String,
      message: jsonSerialization['message'] as String,
    );
  }

  /// Name of the invalid field.
  String field;

  /// Safe, user-facing explanation of the validation failure.
  String message;

  /// Returns a shallow copy of this [QuickPhraseApiValidationException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  QuickPhraseApiValidationException copyWith({
    String? field,
    String? message,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'QuickPhraseApiValidationException',
      'field': field,
      'message': message,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'QuickPhraseApiValidationException',
      'field': field,
      'message': message,
    };
  }

  @override
  String toString() {
    return 'QuickPhraseApiValidationException(field: $field, message: $message)';
  }
}

class _QuickPhraseApiValidationExceptionImpl
    extends QuickPhraseApiValidationException {
  _QuickPhraseApiValidationExceptionImpl({
    required String field,
    required String message,
  }) : super._(
         field: field,
         message: message,
       );

  /// Returns a shallow copy of this [QuickPhraseApiValidationException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  QuickPhraseApiValidationException copyWith({
    String? field,
    String? message,
  }) {
    return QuickPhraseApiValidationException(
      field: field ?? this.field,
      message: message ?? this.message,
    );
  }
}
