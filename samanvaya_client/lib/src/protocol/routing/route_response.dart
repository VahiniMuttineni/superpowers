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
import '../routing/route_step.dart' as _isp7zsjd;
import '../routing/routing_profile.dart' as _i3nlb70e;

/// Ephemeral route calculation result (non-table DTO; never persisted).
abstract class RouteResponse
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RouteResponse._({
    required this.profile,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.geometry,
    required this.steps,
    required this.provider,
    required this.attribution,
    this.accessibilityNotice,
  });

  factory RouteResponse({
    required _i3nlb70e.RoutingProfile profile,
    required double distanceMeters,
    required double durationSeconds,
    required List<_iafawe19.RoutePoint> geometry,
    required List<_isp7zsjd.RouteStep> steps,
    required String provider,
    required String attribution,
    String? accessibilityNotice,
  }) = _RouteResponseImpl;

  factory RouteResponse.fromJson(Map<String, dynamic> jsonSerialization) {
    return RouteResponse(
      profile: _i3nlb70e.RoutingProfile.fromJson(
        (jsonSerialization['profile'] as String),
      ),
      distanceMeters: (jsonSerialization['distanceMeters'] as num).toDouble(),
      durationSeconds: (jsonSerialization['durationSeconds'] as num).toDouble(),
      geometry: _iw536qmh.Protocol().deserialize<List<_iafawe19.RoutePoint>>(
        jsonSerialization['geometry'],
      ),
      steps: _iw536qmh.Protocol().deserialize<List<_isp7zsjd.RouteStep>>(
        jsonSerialization['steps'],
      ),
      provider: jsonSerialization['provider'] as String,
      attribution: jsonSerialization['attribution'] as String,
      accessibilityNotice: jsonSerialization['accessibilityNotice'] as String?,
    );
  }

  /// Profile used to compute the route.
  _i3nlb70e.RoutingProfile profile;

  /// Total route distance in meters as reported by the provider.
  double distanceMeters;

  /// Total estimated duration in seconds as reported by the provider.
  double durationSeconds;

  /// Ordered route polyline coordinates.
  List<_iafawe19.RoutePoint> geometry;

  /// Ordered turn-by-turn instructions from the provider.
  List<_isp7zsjd.RouteStep> steps;

  /// Routing provider identifier (e.g. openrouteservice).
  String provider;

  /// Mandatory visible attribution text required by the provider license.
  String attribution;

  /// Non-certification disclaimer for wheelchair-oriented routes.
  String? accessibilityNotice;

  /// Returns a shallow copy of this [RouteResponse]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RouteResponse copyWith({
    _i3nlb70e.RoutingProfile? profile,
    double? distanceMeters,
    double? durationSeconds,
    List<_iafawe19.RoutePoint>? geometry,
    List<_isp7zsjd.RouteStep>? steps,
    String? provider,
    String? attribution,
    String? accessibilityNotice,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RouteResponse',
      'profile': profile.toJson(),
      'distanceMeters': distanceMeters,
      'durationSeconds': durationSeconds,
      'geometry': geometry.toJson(valueToJson: (v) => v.toJson()),
      'steps': steps.toJson(valueToJson: (v) => v.toJson()),
      'provider': provider,
      'attribution': attribution,
      if (accessibilityNotice != null)
        'accessibilityNotice': accessibilityNotice,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RouteResponse',
      'profile': profile.toJson(),
      'distanceMeters': distanceMeters,
      'durationSeconds': durationSeconds,
      'geometry': geometry.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'steps': steps.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'provider': provider,
      'attribution': attribution,
      if (accessibilityNotice != null)
        'accessibilityNotice': accessibilityNotice,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RouteResponseImpl extends RouteResponse {
  _RouteResponseImpl({
    required _i3nlb70e.RoutingProfile profile,
    required double distanceMeters,
    required double durationSeconds,
    required List<_iafawe19.RoutePoint> geometry,
    required List<_isp7zsjd.RouteStep> steps,
    required String provider,
    required String attribution,
    String? accessibilityNotice,
  }) : super._(
         profile: profile,
         distanceMeters: distanceMeters,
         durationSeconds: durationSeconds,
         geometry: geometry,
         steps: steps,
         provider: provider,
         attribution: attribution,
         accessibilityNotice: accessibilityNotice,
       );

  /// Returns a shallow copy of this [RouteResponse]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RouteResponse copyWith({
    _i3nlb70e.RoutingProfile? profile,
    double? distanceMeters,
    double? durationSeconds,
    List<_iafawe19.RoutePoint>? geometry,
    List<_isp7zsjd.RouteStep>? steps,
    String? provider,
    String? attribution,
    Object? accessibilityNotice = _Undefined,
  }) {
    return RouteResponse(
      profile: profile ?? this.profile,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      geometry: geometry ?? this.geometry.map((e0) => e0.copyWith()).toList(),
      steps: steps ?? this.steps.map((e0) => e0.copyWith()).toList(),
      provider: provider ?? this.provider,
      attribution: attribution ?? this.attribution,
      accessibilityNotice: accessibilityNotice is String?
          ? accessibilityNotice
          : this.accessibilityNotice,
    );
  }
}
