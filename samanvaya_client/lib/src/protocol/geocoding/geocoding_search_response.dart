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
import 'package:samanvaya_client/src/protocol/protocol.dart' as _iw536qmh;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import '../geocoding/geocoding_place.dart' as _ine3v62o;

/// Ephemeral geocoding search response (non-table DTO; never persisted).
abstract class GeocodingSearchResponse
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  GeocodingSearchResponse._({
    required this.places,
    required this.provider,
    required this.attribution,
  });

  factory GeocodingSearchResponse({
    required List<_ine3v62o.GeocodingPlace> places,
    required String provider,
    required String attribution,
  }) = _GeocodingSearchResponseImpl;

  factory GeocodingSearchResponse.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return GeocodingSearchResponse(
      places: _iw536qmh.Protocol().deserialize<List<_ine3v62o.GeocodingPlace>>(
        jsonSerialization['places'],
      ),
      provider: jsonSerialization['provider'] as String,
      attribution: jsonSerialization['attribution'] as String,
    );
  }

  /// Matching geocoding candidates.
  List<_ine3v62o.GeocodingPlace> places;

  /// Provider identifier.
  String provider;

  /// Mandatory attribution text required to be displayed with results.
  String attribution;

  /// Returns a shallow copy of this [GeocodingSearchResponse]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GeocodingSearchResponse copyWith({
    List<_ine3v62o.GeocodingPlace>? places,
    String? provider,
    String? attribution,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GeocodingSearchResponse',
      'places': places.toJson(valueToJson: (v) => v.toJson()),
      'provider': provider,
      'attribution': attribution,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GeocodingSearchResponse',
      'places': places.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'provider': provider,
      'attribution': attribution,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _GeocodingSearchResponseImpl extends GeocodingSearchResponse {
  _GeocodingSearchResponseImpl({
    required List<_ine3v62o.GeocodingPlace> places,
    required String provider,
    required String attribution,
  }) : super._(
         places: places,
         provider: provider,
         attribution: attribution,
       );

  /// Returns a shallow copy of this [GeocodingSearchResponse]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GeocodingSearchResponse copyWith({
    List<_ine3v62o.GeocodingPlace>? places,
    String? provider,
    String? attribution,
  }) {
    return GeocodingSearchResponse(
      places: places ?? this.places.map((e0) => e0.copyWith()).toList(),
      provider: provider ?? this.provider,
      attribution: attribution ?? this.attribution,
    );
  }
}
