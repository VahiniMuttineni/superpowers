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

/// Serializable rate-limit error raised when a user exceeds routing quotas.
abstract class RoutingRateLimitException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  RoutingRateLimitException._({
    required this.retryAfterSeconds,
    required this.message,
  });

  factory RoutingRateLimitException({
    required int retryAfterSeconds,
    required String message,
  }) = _RoutingRateLimitExceptionImpl;

  factory RoutingRateLimitException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return RoutingRateLimitException(
      retryAfterSeconds: jsonSerialization['retryAfterSeconds'] as int,
      message: jsonSerialization['message'] as String,
    );
  }

  /// Minimum seconds to wait before retrying.
  int retryAfterSeconds;

  /// Safe, user-facing explanation.
  String message;

  /// Returns a shallow copy of this [RoutingRateLimitException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoutingRateLimitException copyWith({
    int? retryAfterSeconds,
    String? message,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoutingRateLimitException',
      'retryAfterSeconds': retryAfterSeconds,
      'message': message,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoutingRateLimitException',
      'retryAfterSeconds': retryAfterSeconds,
      'message': message,
    };
  }

  @override
  String toString() {
    return 'RoutingRateLimitException(retryAfterSeconds: $retryAfterSeconds, message: $message)';
  }
}

class _RoutingRateLimitExceptionImpl extends RoutingRateLimitException {
  _RoutingRateLimitExceptionImpl({
    required int retryAfterSeconds,
    required String message,
  }) : super._(
         retryAfterSeconds: retryAfterSeconds,
         message: message,
       );

  /// Returns a shallow copy of this [RoutingRateLimitException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoutingRateLimitException copyWith({
    int? retryAfterSeconds,
    String? message,
  }) {
    return RoutingRateLimitException(
      retryAfterSeconds: retryAfterSeconds ?? this.retryAfterSeconds,
      message: message ?? this.message,
    );
  }
}
