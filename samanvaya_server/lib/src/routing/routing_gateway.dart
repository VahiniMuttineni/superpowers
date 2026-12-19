import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../generated/protocol.dart';

/// Raw upstream routing response returned by a [RoutingGateway].
class GatewayRouteResult {
  const GatewayRouteResult({
    required this.distanceMeters,
    required this.durationSeconds,
    required this.geometry,
    required this.steps,
    required this.provider,
    required this.attribution,
    required this.httpStatusCode,
  });

  final double distanceMeters;
  final double durationSeconds;
  final List<RoutePoint> geometry;
  final List<RouteStep> steps;
  final String provider;
  final String attribution;
  final int httpStatusCode;
}

/// Injectable gateway interface for upstream pedestrian/wheelchair routing.
///
/// Implementations must NEVER log or leak raw API keys, coordinates, or
/// upstream response bodies in exceptions or logs.
abstract interface class RoutingGateway {
  Future<GatewayRouteResult> fetchRoute({
    required RouteRequest request,
    required String apiKey,
    required String orsLanguage,
  });
}

/// OpenRouteService v2 GeoJSON Directions gateway.
///
/// Supports `foot-walking` and `wheelchair` profiles with bounded timeouts,
/// exact provider metrics/instructions, and safe error translation.
class OpenRouteServiceRoutingGateway implements RoutingGateway {
  OpenRouteServiceRoutingGateway({
    http.Client? httpClient,
    this.baseUri,
    this.timeout = defaultTimeout,
  }) : _httpClient = httpClient ?? http.Client();

  static const String providerId = 'openrouteservice';
  static const String attributionText =
      '© openrouteservice by HeiGIT | Data from OpenStreetMap contributors';
  static const Duration defaultTimeout = Duration(seconds: 10);
  static const String _defaultHost = 'https://api.heigit.org';
  static const int _maxRetryAfterSeconds = 3600;

  final http.Client _httpClient;
  final Uri? baseUri;
  final Duration timeout;

  @override
  Future<GatewayRouteResult> fetchRoute({
    required RouteRequest request,
    required String apiKey,
    required String orsLanguage,
  }) async {
    final profileSegment = switch (request.profile) {
      RoutingProfile.walking => 'foot-walking',
      RoutingProfile.wheelchair => 'wheelchair',
    };

    final root = baseUri ?? Uri.parse(_defaultHost);
    final uri = root.replace(
      path: '/openrouteservice/v2/directions/$profileSegment/geojson',
    );

    final body = jsonEncode({
      'coordinates': [
        [request.origin.longitude, request.origin.latitude],
        [request.destination.longitude, request.destination.latitude],
      ],
      'instructions': true,
      'language': orsLanguage,
      'units': 'm',
    });

    final http.Response response;
    try {
      response = await _httpClient
          .post(
            uri,
            headers: {
              'Authorization': apiKey,
              'Content-Type': 'application/json; charset=utf-8',
              'Accept': 'application/geo+json',
              'User-Agent': 'Samanvaya/1.0 (accessibility navigation backend)',
            },
            body: body,
          )
          .timeout(timeout);
    } on TimeoutException {
      throw RoutingUnavailableException(
        reason: 'timeout',
        message: 'Routing service timed out. Please try again.',
      );
    } on http.ClientException {
      throw RoutingUnavailableException(
        reason: 'upstream_error',
        message: 'Could not reach the routing service. Please try again.',
      );
    } on SocketException {
      throw RoutingUnavailableException(
        reason: 'upstream_error',
        message: 'Could not reach the routing service. Please try again.',
      );
    }

    if (response.statusCode == 429) {
      final retryHeader = response.headers['retry-after'];
      final parsedRetry = int.tryParse(retryHeader ?? '') ?? 60;
      throw RoutingRateLimitException(
        retryAfterSeconds: parsedRetry.clamp(1, _maxRetryAfterSeconds),
        message:
            'Routing quota is temporarily busy. Please wait before retrying.',
      );
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw RoutingUnavailableException(
        reason: 'upstream_auth',
        message: 'Routing service authentication is not configured properly.',
      );
    }

    if (response.statusCode == 400 ||
        response.statusCode == 404 ||
        response.statusCode == 422) {
      throw RoutingUnavailableException(
        reason: 'no_route',
        message:
            'No route could be computed between the selected points for this profile.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RoutingUnavailableException(
        reason: 'upstream_error',
        message: 'Routing service is temporarily unavailable.',
      );
    }

    return _parseGeoJsonResponse(response.body, response.statusCode);
  }

  GatewayRouteResult _parseGeoJsonResponse(String rawBody, int statusCode) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawBody);
    } on FormatException {
      throw RoutingUnavailableException(
        reason: 'invalid_response',
        message: 'Routing service returned an unreadable response.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw RoutingUnavailableException(
        reason: 'invalid_response',
        message: 'Routing service returned an unexpected format.',
      );
    }

    final features = decoded['features'];
    if (features is! List || features.isEmpty) {
      throw RoutingUnavailableException(
        reason: 'no_route',
        message: 'No route was returned for the selected points.',
      );
    }

    final firstFeature = features.first;
    if (firstFeature is! Map<String, dynamic>) {
      throw RoutingUnavailableException(
        reason: 'invalid_response',
        message: 'Routing service returned an unexpected route feature.',
      );
    }

    final geometryMap = firstFeature['geometry'];
    final rawCoords = geometryMap is Map<String, dynamic>
        ? geometryMap['coordinates']
        : null;
    if (rawCoords is! List || rawCoords.length < 2) {
      throw RoutingUnavailableException(
        reason: 'invalid_response',
        message: 'Routing service returned invalid route geometry.',
      );
    }

    final geometry = <RoutePoint>[];
    for (final entry in rawCoords) {
      if (entry is List && entry.length >= 2) {
        final lon = _toFiniteDouble(entry[0]);
        final lat = _toFiniteDouble(entry[1]);
        if (lat != null && lon != null) {
          geometry.add(RoutePoint(latitude: lat, longitude: lon));
        }
      }
    }
    if (geometry.length < 2) {
      throw RoutingUnavailableException(
        reason: 'invalid_response',
        message: 'Routing service returned incomplete route coordinates.',
      );
    }

    final properties = firstFeature['properties'];
    final summary = properties is Map<String, dynamic>
        ? properties['summary']
        : null;
    final distanceMeters = summary is Map<String, dynamic>
        ? _toFiniteDouble(summary['distance'])
        : null;
    final durationSeconds = summary is Map<String, dynamic>
        ? _toFiniteDouble(summary['duration'])
        : null;

    if (distanceMeters == null ||
        durationSeconds == null ||
        distanceMeters < 0 ||
        durationSeconds < 0) {
      throw RoutingUnavailableException(
        reason: 'invalid_response',
        message: 'Routing service returned missing distance or duration data.',
      );
    }

    final steps = <RouteStep>[];
    final segments = properties is Map<String, dynamic>
        ? properties['segments']
        : null;
    var lastEndIndex = 0;
    if (segments is List) {
      for (final segment in segments) {
        if (segment is! Map<String, dynamic>) continue;
        final rawSteps = segment['steps'];
        if (rawSteps is! List) continue;
        for (final step in rawSteps) {
          if (step is! Map<String, dynamic>) continue;
          final instruction = step['instruction'];
          if (instruction is! String || instruction.trim().isEmpty) continue;

          final stepDistance = _toFiniteDouble(step['distance']) ?? 0;
          final stepDuration = _toFiniteDouble(step['duration']) ?? 0;
          final rawType = step['type'];
          final maneuverType = rawType is int
              ? rawType
              : (rawType is num && rawType.isFinite ? rawType.toInt() : null);

          final rawName = step['name'];
          final trimmedName = rawName is String ? rawName.trim() : '';
          final streetName = (trimmedName.isNotEmpty && trimmedName != '-')
              ? trimmedName
              : null;

          final rawExit = step['exit_number'];
          final exitNumber = rawExit is int && rawExit > 0
              ? rawExit
              : (rawExit is num && rawExit.isFinite && rawExit > 0
                    ? rawExit.toInt()
                    : null);

          int? startWayPointIndex;
          int? endWayPointIndex;
          final rawWayPoints = step['way_points'];
          if (rawWayPoints is List && rawWayPoints.length == 2) {
            final start = _toIntIndex(rawWayPoints[0]);
            final end = _toIntIndex(rawWayPoints[1]);
            if (start != null &&
                end != null &&
                start >= 0 &&
                end >= start &&
                end < geometry.length &&
                start >= lastEndIndex) {
              startWayPointIndex = start;
              endWayPointIndex = end;
              lastEndIndex = end;
            }
          }

          steps.add(
            RouteStep(
              instruction: instruction.trim(),
              distanceMeters: stepDistance,
              durationSeconds: stepDuration,
              maneuverType: maneuverType,
              startWayPointIndex: startWayPointIndex,
              endWayPointIndex: endWayPointIndex,
              streetName: streetName,
              exitNumber: exitNumber,
            ),
          );
        }
      }
    }

    return GatewayRouteResult(
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      geometry: geometry,
      steps: steps,
      provider: providerId,
      attribution: attributionText,
      httpStatusCode: statusCode,
    );
  }

  int? _toIntIndex(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num && value.isFinite && value == value.toInt()) {
      return value.toInt();
    }
    return null;
  }

  double? _toFiniteDouble(Object? value) {
    if (value is num) {
      final d = value.toDouble();
      return d.isFinite ? d : null;
    }
    return null;
  }
}
