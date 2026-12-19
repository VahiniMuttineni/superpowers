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

/// Serializable error raised when upstream geocoding is unconfigured or unavailable.
abstract class GeocodingUnavailableException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  GeocodingUnavailableException._({
    required this.reason,
    required this.message,
  });

  factory GeocodingUnavailableException({
    required String reason,
    required String message,
  }) = _GeocodingUnavailableExceptionImpl;

  factory GeocodingUnavailableException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return GeocodingUnavailableException(
      reason: jsonSerialization['reason'] as String,
      message: jsonSerialization['message'] as String,
    );
  }

  /// Opaque category (for example: unconfigured, timeout, upstream_error).
  String reason;

  /// Safe, user-facing message (never contains API keys or upstream bodies).
  String message;

  /// Returns a shallow copy of this [GeocodingUnavailableException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GeocodingUnavailableException copyWith({
    String? reason,
    String? message,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GeocodingUnavailableException',
      'reason': reason,
      'message': message,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GeocodingUnavailableException',
      'reason': reason,
      'message': message,
    };
  }

  @override
  String toString() {
    return 'GeocodingUnavailableException(reason: $reason, message: $message)';
  }
}

class _GeocodingUnavailableExceptionImpl extends GeocodingUnavailableException {
  _GeocodingUnavailableExceptionImpl({
    required String reason,
    required String message,
  }) : super._(
         reason: reason,
         message: message,
       );

  /// Returns a shallow copy of this [GeocodingUnavailableException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GeocodingUnavailableException copyWith({
    String? reason,
    String? message,
  }) {
    return GeocodingUnavailableException(
      reason: reason ?? this.reason,
      message: message ?? this.message,
    );
  }
}
