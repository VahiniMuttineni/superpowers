import 'package:samanvaya_client/samanvaya_client.dart' as sp;
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

/// Pedestrian routing mode matching Serverpod's `RoutingProfile`.
enum RoutingMode { walking, wheelchair }

/// Ephemeral geographic coordinate (never persisted or logged).
@immutable
class GeoCoordinate {
  const GeoCoordinate({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  bool get isValid =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoCoordinate &&
          other.latitude == latitude &&
          other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);
}

/// Single turn-by-turn instruction returned by a routing provider.
@immutable
class RouteInstruction {
  const RouteInstruction({
    required this.instruction,
    required this.distanceMeters,
    required this.durationSeconds,
    this.maneuverType,
    this.startWayPointIndex,
    this.endWayPointIndex,
    this.streetName,
    this.exitNumber,
  });

  final String instruction;
  final double distanceMeters;
  final double durationSeconds;
  final int? maneuverType;

  /// Optional inclusive start index into [ComputedRoute.geometry].
  final int? startWayPointIndex;

  /// Optional inclusive end index into [ComputedRoute.geometry].
  final int? endWayPointIndex;

  /// Optional street or walkway name reported by the provider.
  final String? streetName;

  /// Optional roundabout exit number reported by the provider.
  final int? exitNumber;

  /// Whether this instruction has valid, in-bounds geometry indices for
  /// [geometryLength].
  bool hasValidIndicesFor(int geometryLength) {
    final start = startWayPointIndex;
    final end = endWayPointIndex;
    return start != null &&
        end != null &&
        start >= 0 &&
        end >= start &&
        end < geometryLength;
  }
}

/// Ephemeral calculated route returned by [RoutingService].
///
/// Do NOT persist [geometry], origin, or destination coordinates to local
/// storage or PostgreSQL by default.
@immutable
class ComputedRoute {
  const ComputedRoute({
    required this.mode,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.geometry,
    required this.steps,
    required this.provider,
    required this.attribution,
    this.accessibilityNotice,
    this.isMockData = false,
  });

  final RoutingMode mode;
  final double distanceMeters;
  final double durationSeconds;
  final List<GeoCoordinate> geometry;
  final List<RouteInstruction> steps;
  final String provider;
  final String attribution;

  /// Non-certification notice for wheelchair-oriented routes.
  ///
  /// Wheelchair routes are best-effort OpenStreetMap guidance and MUST never
  /// be presented as certified accessible or guaranteed obstacle-free.
  final String? accessibilityNotice;

  /// `true` only when produced by [MockRoutingService] for tests/preview.
  final bool isMockData;

  /// `true` only when [geometry] has at least 2 points, [steps] is non-empty,
  /// and every step carries valid, monotonically ordered waypoint indices.
  bool get hasVerifiedManeuverGeometry {
    if (geometry.length < 2 || steps.isEmpty) {
      return false;
    }
    var lastEnd = 0;
    for (final step in steps) {
      if (!step.hasValidIndicesFor(geometry.length)) {
        return false;
      }
      if (step.startWayPointIndex! < lastEnd) {
        return false;
      }
      lastEnd = step.endWayPointIndex!;
    }
    return true;
  }
}

/// Raised when routing inputs fail validation.
class RoutingValidationError implements Exception {
  const RoutingValidationError({required this.field, required this.message});

  final String field;
  final String message;

  @override
  String toString() => 'RoutingValidationError($field): $message';
}

/// Raised when routing quota limits are exceeded.
class RoutingRateLimitError implements Exception {
  const RoutingRateLimitError({
    required this.retryAfterSeconds,
    required this.message,
  });

  final int retryAfterSeconds;
  final String message;

  @override
  String toString() =>
      'RoutingRateLimitError(retryAfter=${retryAfterSeconds}s): $message';
}

/// Raised when live routing is unconfigured, unauthorized, or unavailable.
class RoutingUnavailableError implements Exception {
  const RoutingUnavailableError({required this.reason, required this.message});

  final String reason;
  final String message;

  @override
  String toString() => 'RoutingUnavailableError($reason): $message';
}

/// Shared contract for pedestrian and wheelchair-oriented route calculation.
///
/// Live requests go through Serverpod's authenticated `routing.computeRoute`
/// endpoint so API keys remain strictly server-side.
abstract interface class RoutingService {
  Future<ComputedRoute> computeRoute({
    required GeoCoordinate origin,
    required GeoCoordinate destination,
    required RoutingMode mode,
    String language = 'en',
  });
}

/// Thin RPC adapter over `client.routing` for deterministic unit testing.
abstract interface class RoutingRpcGateway {
  Future<sp.RouteResponse> computeRoute(sp.RouteRequest request);
}

/// Production [RoutingRpcGateway] forwarding to the generated Serverpod client.
class ClientRoutingRpcGateway implements RoutingRpcGateway {
  const ClientRoutingRpcGateway(this._client);

  final sp.Client _client;

  @override
  Future<sp.RouteResponse> computeRoute(sp.RouteRequest request) =>
      _client.routing.computeRoute(request);
}

/// Serverpod-backed [RoutingService] that requires an authenticated session.
///
/// Never silently falls back to [MockRoutingService] when a request fails.
class ServerpodRoutingService implements RoutingService {
  ServerpodRoutingService({
    required this._gateway,
    required this._isAuthenticatedProvider,
  });

  factory ServerpodRoutingService.fromClient({required sp.Client client}) {
    return ServerpodRoutingService(
      gateway: ClientRoutingRpcGateway(client),
      isAuthenticatedProvider: () => client.auth.isAuthenticated,
    );
  }

  final RoutingRpcGateway _gateway;
  final bool Function() _isAuthenticatedProvider;

  @override
  Future<ComputedRoute> computeRoute({
    required GeoCoordinate origin,
    required GeoCoordinate destination,
    required RoutingMode mode,
    String language = 'en',
  }) async {
    if (!origin.isValid) {
      throw const RoutingValidationError(
        field: 'origin',
        message: 'Starting coordinates are invalid.',
      );
    }
    if (!destination.isValid) {
      throw const RoutingValidationError(
        field: 'destination',
        message: 'Destination coordinates are invalid.',
      );
    }
    if (!_isAuthenticatedProvider()) {
      throw const RoutingUnavailableError(
        reason: 'auth_required',
        message: 'Sign in to calculate live walking or wheelchair routes.',
      );
    }

    final request = sp.RouteRequest(
      origin: sp.RoutePoint(
        latitude: origin.latitude,
        longitude: origin.longitude,
      ),
      destination: sp.RoutePoint(
        latitude: destination.latitude,
        longitude: destination.longitude,
      ),
      profile: mode == RoutingMode.wheelchair
          ? sp.RoutingProfile.wheelchair
          : sp.RoutingProfile.walking,
      language: language,
    );

    try {
      final response = await _gateway.computeRoute(request);
      return ComputedRoute(
        mode: response.profile == sp.RoutingProfile.wheelchair
            ? RoutingMode.wheelchair
            : RoutingMode.walking,
        distanceMeters: response.distanceMeters,
        durationSeconds: response.durationSeconds,
        geometry: response.geometry
            .map(
              (pt) =>
                  GeoCoordinate(latitude: pt.latitude, longitude: pt.longitude),
            )
            .toList(growable: false),
        steps: response.steps
            .map(
              (step) => RouteInstruction(
                instruction: step.instruction,
                distanceMeters: step.distanceMeters,
                durationSeconds: step.durationSeconds,
                maneuverType: step.maneuverType,
                startWayPointIndex: step.startWayPointIndex,
                endWayPointIndex: step.endWayPointIndex,
                streetName: step.streetName,
                exitNumber: step.exitNumber,
              ),
            )
            .toList(growable: false),
        provider: response.provider,
        attribution: response.attribution,
        accessibilityNotice: response.accessibilityNotice,
        isMockData: false,
      );
    } on sp.RoutingValidationException catch (e) {
      throw RoutingValidationError(field: e.field, message: e.message);
    } on sp.RoutingRateLimitException catch (e) {
      throw RoutingRateLimitError(
        retryAfterSeconds: e.retryAfterSeconds,
        message: e.message,
      );
    } on sp.RoutingUnavailableException catch (e) {
      throw RoutingUnavailableError(reason: e.reason, message: e.message);
    } catch (_) {
      throw const RoutingUnavailableError(
        reason: 'network_error',
        message: 'Could not reach the routing service. Please try again.',
      );
    }
  }
}

/// Deterministic mock [RoutingService] for unit/widget tests only.
///
/// Marks every returned route with `isMockData: true` so UI code never
/// presents fixture data as a live OpenRouteService response.
class MockRoutingService implements RoutingService {
  MockRoutingService({this.errorToThrow, this.customRoute});

  final Object? errorToThrow;
  final ComputedRoute? customRoute;

  int callCount = 0;

  static const String defaultWheelchairNotice =
      'Best-effort route from OpenStreetMap data. '
      'Not certified accessible or guaranteed obstacle-free.';

  @override
  Future<ComputedRoute> computeRoute({
    required GeoCoordinate origin,
    required GeoCoordinate destination,
    required RoutingMode mode,
    String language = 'en',
  }) async {
    callCount++;
    if (!origin.isValid) {
      throw const RoutingValidationError(
        field: 'origin',
        message: 'Starting coordinates are invalid.',
      );
    }
    if (!destination.isValid) {
      throw const RoutingValidationError(
        field: 'destination',
        message: 'Destination coordinates are invalid.',
      );
    }
    final error = errorToThrow;
    if (error != null) {
      throw error;
    }
    final override = customRoute;
    if (override != null) {
      return override;
    }

    final midLat = (origin.latitude + destination.latitude) / 2;
    final midLon = (origin.longitude + destination.longitude) / 2;
    return ComputedRoute(
      mode: mode,
      distanceMeters: 450,
      durationSeconds: mode == RoutingMode.wheelchair ? 420 : 340,
      geometry: <GeoCoordinate>[
        origin,
        GeoCoordinate(latitude: midLat, longitude: midLon),
        destination,
      ],
      steps: const <RouteInstruction>[
        RouteInstruction(
          instruction: 'Mock step 1: Proceed straight along the walkway.',
          distanceMeters: 225,
          durationSeconds: 170,
          maneuverType: 11,
          startWayPointIndex: 0,
          endWayPointIndex: 1,
          streetName: 'Mock Walkway',
        ),
        RouteInstruction(
          instruction: 'Mock step 2: Arrive at destination on the right.',
          distanceMeters: 225,
          durationSeconds: 170,
          maneuverType: 10,
          startWayPointIndex: 1,
          endWayPointIndex: 2,
        ),
      ],
      provider: 'mock',
      attribution: 'Simulated route fixture (testing only)',
      accessibilityNotice: mode == RoutingMode.wheelchair
          ? defaultWheelchairNotice
          : null,
      isMockData: true,
    );
  }
}
