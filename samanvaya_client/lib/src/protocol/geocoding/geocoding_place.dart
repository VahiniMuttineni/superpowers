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

/// Single ephemeral geocoding search candidate (non-table DTO; never persisted).
abstract class GeocodingPlace
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GeocodingPlace._({
    required this.name,
    required this.formattedAddress,
    required this.latitude,
    required this.longitude,
    required this.provider,
    required this.attribution,
  });

  factory GeocodingPlace({
    required String name,
    required String formattedAddress,
    required double latitude,
    required double longitude,
    required String provider,
    required String attribution,
  }) = _GeocodingPlaceImpl;

  factory GeocodingPlace.fromJson(Map<String, dynamic> jsonSerialization) {
    return GeocodingPlace(
      name: jsonSerialization['name'] as String,
      formattedAddress: jsonSerialization['formattedAddress'] as String,
      latitude: (jsonSerialization['latitude'] as num).toDouble(),
      longitude: (jsonSerialization['longitude'] as num).toDouble(),
      provider: jsonSerialization['provider'] as String,
      attribution: jsonSerialization['attribution'] as String,
    );
  }

  /// Concise place or venue name.
  String name;

  /// Formatted full address or label from the provider.
  String formattedAddress;

  /// Latitude in decimal degrees (-90..90).
  double latitude;

  /// Longitude in decimal degrees (-180..180).
  double longitude;

  /// Provider identifier (for example: openrouteservice_pelias).
  String provider;

  /// Mandatory attribution text required by the provider license.
  String attribution;

  /// Returns a shallow copy of this [GeocodingPlace]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GeocodingPlace copyWith({
    String? name,
    String? formattedAddress,
    double? latitude,
    double? longitude,
    String? provider,
    String? attribution,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GeocodingPlace',
      'name': name,
      'formattedAddress': formattedAddress,
      'latitude': latitude,
      'longitude': longitude,
      'provider': provider,
      'attribution': attribution,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GeocodingPlace',
      'name': name,
      'formattedAddress': formattedAddress,
      'latitude': latitude,
      'longitude': longitude,
      'provider': provider,
      'attribution': attribution,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _GeocodingPlaceImpl extends GeocodingPlace {
  _GeocodingPlaceImpl({
    required String name,
    required String formattedAddress,
    required double latitude,
    required double longitude,
    required String provider,
    required String attribution,
  }) : super._(
         name: name,
         formattedAddress: formattedAddress,
         latitude: latitude,
         longitude: longitude,
         provider: provider,
         attribution: attribution,
       );

  /// Returns a shallow copy of this [GeocodingPlace]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GeocodingPlace copyWith({
    String? name,
    String? formattedAddress,
    double? latitude,
    double? longitude,
    String? provider,
    String? attribution,
  }) {
    return GeocodingPlace(
      name: name ?? this.name,
      formattedAddress: formattedAddress ?? this.formattedAddress,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      provider: provider ?? this.provider,
      attribution: attribution ?? this.attribution,
    );
  }
}
