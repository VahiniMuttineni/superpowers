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
import '../routing/route_point.dart' as _iafawe19;
import '../routing/routing_profile.dart' as _i3nlb70e;

/// Ephemeral route calculation request (non-table DTO; never persisted).
abstract class RouteRequest
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RouteRequest._({
    required this.origin,
    required this.destination,
    required this.profile,
    String? language,
  }) : language = language ?? 'en';

  factory RouteRequest({
    required _iafawe19.RoutePoint origin,
    required _iafawe19.RoutePoint destination,
    required _i3nlb70e.RoutingProfile profile,
    String? language,
  }) = _RouteRequestImpl;

  factory RouteRequest.fromJson(Map<String, dynamic> jsonSerialization) {
    return RouteRequest(
      origin: _iw536qmh.Protocol().deserialize<_iafawe19.RoutePoint>(
        jsonSerialization['origin'],
      ),
      destination: _iw536qmh.Protocol().deserialize<_iafawe19.RoutePoint>(
        jsonSerialization['destination'],
      ),
      profile: _i3nlb70e.RoutingProfile.fromJson(
        (jsonSerialization['profile'] as String),
      ),
      language: jsonSerialization['language'] as String?,
    );
  }

  /// Starting geographic coordinate.
  _iafawe19.RoutePoint origin;

  /// Destination geographic coordinate.
  _iafawe19.RoutePoint destination;

  /// Desired pedestrian routing profile.
  _i3nlb70e.RoutingProfile profile;

  /// Optional BCP-47 language tag for turn-by-turn instructions.
  String language;

  /// Returns a shallow copy of this [RouteRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RouteRequest copyWith({
    _iafawe19.RoutePoint? origin,
    _iafawe19.RoutePoint? destination,
    _i3nlb70e.RoutingProfile? profile,
    String? language,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RouteRequest',
      'origin': origin.toJson(),
      'destination': destination.toJson(),
      'profile': profile.toJson(),
      'language': language,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RouteRequest',
      'origin': origin.toJsonForProtocol(),
      'destination': destination.toJsonForProtocol(),
      'profile': profile.toJson(),
      'language': language,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _RouteRequestImpl extends RouteRequest {
  _RouteRequestImpl({
    required _iafawe19.RoutePoint origin,
    required _iafawe19.RoutePoint destination,
    required _i3nlb70e.RoutingProfile profile,
    String? language,
  }) : super._(
         origin: origin,
         destination: destination,
         profile: profile,
         language: language,
       );

  /// Returns a shallow copy of this [RouteRequest]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RouteRequest copyWith({
    _iafawe19.RoutePoint? origin,
    _iafawe19.RoutePoint? destination,
    _i3nlb70e.RoutingProfile? profile,
    String? language,
  }) {
    return RouteRequest(
      origin: origin ?? this.origin.copyWith(),
      destination: destination ?? this.destination.copyWith(),
      profile: profile ?? this.profile,
      language: language ?? this.language,
    );
  }
}
