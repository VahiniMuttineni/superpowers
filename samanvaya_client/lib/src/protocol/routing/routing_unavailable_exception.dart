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

/// Serializable error raised when upstream routing is unconfigured or unavailable.
abstract class RoutingUnavailableException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  RoutingUnavailableException._({
    required this.reason,
    required this.message,
  });

  factory RoutingUnavailableException({
    required String reason,
    required String message,
  }) = _RoutingUnavailableExceptionImpl;

  factory RoutingUnavailableException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return RoutingUnavailableException(
      reason: jsonSerialization['reason'] as String,
      message: jsonSerialization['message'] as String,
    );
  }

  /// Opaque category (for example: unconfigured, timeout, upstream_error).
  String reason;

  /// Safe, user-facing message (never contains API keys or upstream bodies).
  String message;

  /// Returns a shallow copy of this [RoutingUnavailableException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoutingUnavailableException copyWith({
    String? reason,
    String? message,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoutingUnavailableException',
      'reason': reason,
      'message': message,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoutingUnavailableException',
      'reason': reason,
      'message': message,
    };
  }

  @override
  String toString() {
    return 'RoutingUnavailableException(reason: $reason, message: $message)';
  }
}

class _RoutingUnavailableExceptionImpl extends RoutingUnavailableException {
  _RoutingUnavailableExceptionImpl({
    required String reason,
    required String message,
  }) : super._(
         reason: reason,
         message: message,
       );

  /// Returns a shallow copy of this [RoutingUnavailableException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoutingUnavailableException copyWith({
    String? reason,
    String? message,
  }) {
    return RoutingUnavailableException(
      reason: reason ?? this.reason,
      message: message ?? this.message,
    );
  }
}
