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

/// Single turn-by-turn routing instruction returned by the routing provider.
abstract class RouteStep
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  RouteStep._({
    required this.instruction,
    required this.distanceMeters,
    required this.durationSeconds,
    this.maneuverType,
    this.startWayPointIndex,
    this.endWayPointIndex,
    this.streetName,
    this.exitNumber,
  });

  factory RouteStep({
    required String instruction,
    required double distanceMeters,
    required double durationSeconds,
    int? maneuverType,
    int? startWayPointIndex,
    int? endWayPointIndex,
    String? streetName,
    int? exitNumber,
  }) = _RouteStepImpl;

  factory RouteStep.fromJson(Map<String, dynamic> jsonSerialization) {
    return RouteStep(
      instruction: jsonSerialization['instruction'] as String,
      distanceMeters: (jsonSerialization['distanceMeters'] as num).toDouble(),
      durationSeconds: (jsonSerialization['durationSeconds'] as num).toDouble(),
      maneuverType: jsonSerialization['maneuverType'] as int?,
      startWayPointIndex: jsonSerialization['startWayPointIndex'] as int?,
      endWayPointIndex: jsonSerialization['endWayPointIndex'] as int?,
      streetName: jsonSerialization['streetName'] as String?,
      exitNumber: jsonSerialization['exitNumber'] as int?,
    );
  }

  /// Human-readable instruction from the routing provider.
  String instruction;

  /// Step distance in meters as reported by the provider.
  double distanceMeters;

  /// Step duration in seconds as reported by the provider.
  double durationSeconds;

  /// Optional provider maneuver type code.
  int? maneuverType;

  /// Optional inclusive start index into RouteResponse.geometry (ORS way_points[0]).
  int? startWayPointIndex;

  /// Optional inclusive end index into RouteResponse.geometry (ORS way_points[1]).
  int? endWayPointIndex;

  /// Optional street or path name reported by the provider.
  String? streetName;

  /// Optional roundabout exit number reported by the provider.
  int? exitNumber;

  /// Returns a shallow copy of this [RouteStep]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  RouteStep copyWith({
    String? instruction,
    double? distanceMeters,
    double? durationSeconds,
    int? maneuverType,
    int? startWayPointIndex,
    int? endWayPointIndex,
    String? streetName,
    int? exitNumber,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'RouteStep',
      'instruction': instruction,
      'distanceMeters': distanceMeters,
      'durationSeconds': durationSeconds,
      if (maneuverType != null) 'maneuverType': maneuverType,
      if (startWayPointIndex != null) 'startWayPointIndex': startWayPointIndex,
      if (endWayPointIndex != null) 'endWayPointIndex': endWayPointIndex,
      if (streetName != null) 'streetName': streetName,
      if (exitNumber != null) 'exitNumber': exitNumber,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'RouteStep',
      'instruction': instruction,
      'distanceMeters': distanceMeters,
      'durationSeconds': durationSeconds,
      if (maneuverType != null) 'maneuverType': maneuverType,
      if (startWayPointIndex != null) 'startWayPointIndex': startWayPointIndex,
      if (endWayPointIndex != null) 'endWayPointIndex': endWayPointIndex,
      if (streetName != null) 'streetName': streetName,
      if (exitNumber != null) 'exitNumber': exitNumber,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RouteStepImpl extends RouteStep {
  _RouteStepImpl({
    required String instruction,
    required double distanceMeters,
    required double durationSeconds,
    int? maneuverType,
    int? startWayPointIndex,
    int? endWayPointIndex,
    String? streetName,
    int? exitNumber,
  }) : super._(
         instruction: instruction,
         distanceMeters: distanceMeters,
         durationSeconds: durationSeconds,
         maneuverType: maneuverType,
         startWayPointIndex: startWayPointIndex,
         endWayPointIndex: endWayPointIndex,
         streetName: streetName,
         exitNumber: exitNumber,
       );

  /// Returns a shallow copy of this [RouteStep]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  RouteStep copyWith({
    String? instruction,
    double? distanceMeters,
    double? durationSeconds,
    Object? maneuverType = _Undefined,
    Object? startWayPointIndex = _Undefined,
    Object? endWayPointIndex = _Undefined,
    Object? streetName = _Undefined,
    Object? exitNumber = _Undefined,
  }) {
    return RouteStep(
      instruction: instruction ?? this.instruction,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      maneuverType: maneuverType is int? ? maneuverType : this.maneuverType,
      startWayPointIndex: startWayPointIndex is int?
          ? startWayPointIndex
          : this.startWayPointIndex,
      endWayPointIndex: endWayPointIndex is int?
          ? endWayPointIndex
          : this.endWayPointIndex,
      streetName: streetName is String? ? streetName : this.streetName,
      exitNumber: exitNumber is int? ? exitNumber : this.exitNumber,
    );
  }
}
