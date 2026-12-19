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

/// Ephemeral geographic coordinate pair (non-table DTO; never persisted).
abstract class RoutePoint
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RoutePoint._({
    required this.latitude,
    required this.longitude,
  });

  factory RoutePoint({
    required double latitude,
    required double longitude,
  }) = _RoutePointImpl;

  factory RoutePoint.fromJson(Map<String, dynamic> jsonSerialization) {
    return RoutePoint(
      latitude: (jsonSerialization['latitude'] as num).toDouble(),
      longitude: (jsonSerialization['longitude'] as num).toDouble(),
    );
  }

  /// Latitude in decimal degrees (-90 to 90).
  double latitude;

  /// Longitude in decimal degrees (-180 to 180).
  double longitude;

  /// Returns a shallow copy of this [RoutePoint]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RoutePoint copyWith({
    double? latitude,
    double? longitude,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RoutePoint',
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RoutePoint',
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RoutePointImpl extends RoutePoint {
  _RoutePointImpl({
    required double latitude,
    required double longitude,
  }) : super._(
         latitude: latitude,
         longitude: longitude,
       );

  /// Returns a shallow copy of this [RoutePoint]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RoutePoint copyWith({
    double? latitude,
    double? longitude,
  }) {
    return RoutePoint(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }
}
