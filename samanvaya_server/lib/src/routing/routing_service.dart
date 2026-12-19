import 'dart:math' as math;

import '../generated/protocol.dart';
import 'routing_gateway.dart';
import 'routing_rate_limiter.dart';

/// Server-side orchestration for pedestrian and wheelchair-oriented routing.
///
/// Enforces validation, per-user rate limits, managed secret presence, and
/// privacy-safe error handling without persisting or logging coordinates.
class RoutingService {
  RoutingService({
    required this.gateway,
    PerUserRoutingRateLimiter? rateLimiter,
  }) : rateLimiter = rateLimiter ?? PerUserRoutingRateLimiter();

  /// Upper bound on straight-line distance for MVP walking/wheelchair requests.
  static const double maxStraightLineDistanceMeters = 50000;

  /// Minimum separation to reject trivial identical origin/destination queries.
  static const double minSeparationMeters = 5;

  /// Mandatory non-certification disclaimer attached to wheelchair routes.
  static const String wheelchairAccessibilityNotice =
      'Best-effort route from OpenStreetMap data. '
      'Not certified accessible or guaranteed obstacle-free; '
      'verify steps, kerbs, slopes, and closures along your path.';

  static final RegExp _bcp47Pattern = RegExp(
    r'^[a-zA-Z]{2,3}(-[a-zA-Z0-9]{2,8})*$',
  );

  final RoutingGateway gateway;
  final PerUserRoutingRateLimiter rateLimiter;

  /// Validates [request], enforces [rateLimiter] for [userKey], verifies
  /// [apiKey], and delegates route calculation to [gateway].
  Future<RouteResponse> computeRoute({
    required String userKey,
    required RouteRequest request,
    required String? apiKey,
  }) async {
    _validatePoint(request.origin, 'origin');
    _validatePoint(request.destination, 'destination');
    final orsLanguage = _validateAndNormalizeLanguage(request.language);

    final straightLineMeters = haversineDistanceMeters(
      request.origin,
      request.destination,
    );
    if (straightLineMeters < minSeparationMeters) {
      throw RoutingValidationException(
        field: 'destination',
        message: 'Destination must be distinct from your starting point.',
      );
    }
    if (straightLineMeters > maxStraightLineDistanceMeters) {
      throw RoutingValidationException(
        field: 'destination',
        message:
            'Route exceeds the 50 km limit for pedestrian and wheelchair requests.',
      );
    }

    final trimmedKey = apiKey?.trim();
    if (trimmedKey == null || trimmedKey.isEmpty) {
      throw RoutingUnavailableException(
        reason: 'unconfigured',
        message: 'Routing service is not yet configured on this server.',
      );
    }

    final decision = rateLimiter.acquire(userKey);
    if (!decision.allowed) {
      throw RoutingRateLimitException(
        retryAfterSeconds: decision.retryAfterSeconds,
        message: 'Too many route requests. Please wait before trying again.',
      );
    }

    final result = await gateway.fetchRoute(
      request: request,
      apiKey: trimmedKey,
      orsLanguage: orsLanguage,
    );

    return RouteResponse(
      profile: request.profile,
      distanceMeters: result.distanceMeters,
      durationSeconds: result.durationSeconds,
      geometry: result.geometry,
      steps: result.steps,
      provider: result.provider,
      attribution: result.attribution,
      accessibilityNotice: request.profile == RoutingProfile.wheelchair
          ? wheelchairAccessibilityNotice
          : null,
    );
  }

  void _validatePoint(RoutePoint point, String field) {
    if (!point.latitude.isFinite ||
        !point.longitude.isFinite ||
        point.latitude < -90 ||
        point.latitude > 90 ||
        point.longitude < -180 ||
        point.longitude > 180) {
      throw RoutingValidationException(
        field: field,
        message: 'Coordinates must be finite values within valid bounds.',
      );
    }
  }

  String _validateAndNormalizeLanguage(String rawLanguage) {
    final trimmed = rawLanguage.trim();
    if (trimmed.isEmpty) {
      return 'en';
    }
    if (!_bcp47Pattern.hasMatch(trimmed)) {
      throw RoutingValidationException(
        field: 'language',
        message: 'Language must be a valid BCP-47 tag (for example: en).',
      );
    }
    return trimmed.split('-').first.toLowerCase();
  }

  /// Great-circle distance in meters using the Haversine formula.
  static double haversineDistanceMeters(RoutePoint a, RoutePoint b) {
    const earthRadiusMeters = 6371000.0;
    final lat1 = a.latitude * math.pi / 180;
    final lat2 = b.latitude * math.pi / 180;
    final dLat = (b.latitude - a.latitude) * math.pi / 180;
    final dLon = (b.longitude - a.longitude) * math.pi / 180;

    final sinDLat = math.sin(dLat / 2);
    final sinDLon = math.sin(dLon / 2);
    final h =
        sinDLat * sinDLat + math.cos(lat1) * math.cos(lat2) * sinDLon * sinDLon;
    final c = 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
    return earthRadiusMeters * c;
  }
}
