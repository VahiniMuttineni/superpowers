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

/// Ephemeral geocoding search request (non-table DTO; never persisted).
abstract class GeocodingSearchRequest
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GeocodingSearchRequest._({
    required this.query,
    int? limit,
    this.focusLatitude,
    this.focusLongitude,
  }) : limit = limit ?? 5;

  factory GeocodingSearchRequest({
    required String query,
    int? limit,
    double? focusLatitude,
    double? focusLongitude,
  }) = _GeocodingSearchRequestImpl;

  factory GeocodingSearchRequest.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return GeocodingSearchRequest(
      query: jsonSerialization['query'] as String,
      limit: jsonSerialization['limit'] as int?,
      focusLatitude: (jsonSerialization['focusLatitude'] as num?)?.toDouble(),
      focusLongitude: (jsonSerialization['focusLongitude'] as num?)?.toDouble(),
    );
  }

  /// Explicit place or address query submitted by the user.
  String query;

  /// Optional maximum number of results to return (clamped to 1..5).
  int limit;

  /// Optional focus latitude to bias search results nearby (-90..90).
  double? focusLatitude;

  /// Optional focus longitude to bias search results nearby (-180..180).
  double? focusLongitude;

  /// Returns a shallow copy of this [GeocodingSearchRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GeocodingSearchRequest copyWith({
    String? query,
    int? limit,
    double? focusLatitude,
    double? focusLongitude,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GeocodingSearchRequest',
      'query': query,
      'limit': limit,
      if (focusLatitude != null) 'focusLatitude': focusLatitude,
      if (focusLongitude != null) 'focusLongitude': focusLongitude,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GeocodingSearchRequest',
      'query': query,
      'limit': limit,
      if (focusLatitude != null) 'focusLatitude': focusLatitude,
      if (focusLongitude != null) 'focusLongitude': focusLongitude,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _GeocodingSearchRequestImpl extends GeocodingSearchRequest {
  _GeocodingSearchRequestImpl({
    required String query,
    int? limit,
    double? focusLatitude,
    double? focusLongitude,
  }) : super._(
         query: query,
         limit: limit,
         focusLatitude: focusLatitude,
         focusLongitude: focusLongitude,
       );

  /// Returns a shallow copy of this [GeocodingSearchRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GeocodingSearchRequest copyWith({
    String? query,
    int? limit,
    Object? focusLatitude = _Undefined,
    Object? focusLongitude = _Undefined,
  }) {
    return GeocodingSearchRequest(
      query: query ?? this.query,
      limit: limit ?? this.limit,
      focusLatitude: focusLatitude is double?
          ? focusLatitude
          : this.focusLatitude,
      focusLongitude: focusLongitude is double?
          ? focusLongitude
          : this.focusLongitude,
    );
  }
}
