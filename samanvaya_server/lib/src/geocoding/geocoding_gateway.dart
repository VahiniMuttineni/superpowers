import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../generated/protocol.dart';

/// Raw upstream geocoding result returned by a [GeocodingGateway].
class GatewayGeocodingResult {
  const GatewayGeocodingResult({
    required this.places,
    required this.provider,
    required this.attribution,
    required this.httpStatusCode,
  });

  final List<GeocodingPlace> places;
  final String provider;
  final String attribution;
  final int httpStatusCode;
}

/// Injectable gateway interface for upstream explicit destination search.
///
/// Implementations must NEVER log or leak API keys, search text, focus
/// coordinates, or upstream response bodies.
abstract interface class GeocodingGateway {
  Future<GatewayGeocodingResult> search({
    required GeocodingSearchRequest request,
    required String apiKey,
  });
}

/// OpenRouteService Pelias v1 forward geocoding gateway (`/geocode/search`).
///
/// Sends `apiKey` in the `Authorization` header (never in URL query strings).
class OpenRouteServiceGeocodingGateway implements GeocodingGateway {
  OpenRouteServiceGeocodingGateway({
    http.Client? httpClient,
    this.baseUri,
    this.timeout = defaultTimeout,
  }) : _httpClient = httpClient ?? http.Client();

  static const String providerId = 'openrouteservice_pelias';
  static const String attributionText =
      '© openrouteservice by HeiGIT | Data from OpenStreetMap contributors';
  static const Duration defaultTimeout = Duration(seconds: 8);
  static const String _defaultHost = 'https://api.heigit.org';
  static const int _maxRetryAfterSeconds = 3600;

  final http.Client _httpClient;
  final Uri? baseUri;
  final Duration timeout;

  @override
  Future<GatewayGeocodingResult> search({
    required GeocodingSearchRequest request,
    required String apiKey,
  }) async {
    final queryParams = <String, String>{
      'text': request.query.trim(),
      'size': '${request.limit.clamp(1, 5)}',
    };
    if (request.focusLatitude != null && request.focusLongitude != null) {
      queryParams['focus.point.lat'] = '${request.focusLatitude}';
      queryParams['focus.point.lon'] = '${request.focusLongitude}';
    }

    final root = baseUri ?? Uri.parse(_defaultHost);
    final uri = root.replace(
      path: '/pelias/v1/search',
      queryParameters: queryParams,
    );

    final http.Response response;
    try {
      response = await _httpClient
          .get(
            uri,
            headers: {
              'Authorization': apiKey,
              'Accept': 'application/json',
              'User-Agent': 'Samanvaya/1.0 (accessibility navigation backend)',
            },
          )
          .timeout(timeout);
    } on TimeoutException {
      throw GeocodingUnavailableException(
        reason: 'timeout',
        message: 'Destination search timed out. Please try again.',
      );
    } on http.ClientException {
      throw GeocodingUnavailableException(
        reason: 'upstream_error',
        message: 'Could not reach destination search. Please try again.',
      );
    } on SocketException {
      throw GeocodingUnavailableException(
        reason: 'upstream_error',
        message: 'Could not reach destination search. Please try again.',
      );
    }

    if (response.statusCode == 429) {
      final retryHeader = response.headers['retry-after'];
      final parsedRetry = int.tryParse(retryHeader ?? '') ?? 60;
      throw GeocodingRateLimitException(
        retryAfterSeconds: parsedRetry.clamp(1, _maxRetryAfterSeconds),
        message:
            'Search quota is temporarily busy. Please wait before retrying.',
      );
    }

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw GeocodingUnavailableException(
        reason: 'upstream_auth',
        message: 'Geocoding service authentication is not configured properly.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw GeocodingUnavailableException(
        reason: 'upstream_error',
        message: 'Destination search is temporarily unavailable.',
      );
    }

    return _parsePeliasResponse(response.body, response.statusCode);
  }

  GatewayGeocodingResult _parsePeliasResponse(String rawBody, int statusCode) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawBody);
    } on FormatException {
      throw GeocodingUnavailableException(
        reason: 'invalid_response',
        message: 'Destination search returned an unreadable response.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw GeocodingUnavailableException(
        reason: 'invalid_response',
        message: 'Destination search returned an unexpected format.',
      );
    }

    final features = decoded['features'];
    if (features is! List) {
      throw GeocodingUnavailableException(
        reason: 'invalid_response',
        message: 'Destination search returned missing results data.',
      );
    }

    final places = <GeocodingPlace>[];
    for (final feature in features) {
      if (feature is! Map<String, dynamic>) continue;
      final geometry = feature['geometry'];
      final coords = geometry is Map<String, dynamic>
          ? geometry['coordinates']
          : null;
      if (coords is! List || coords.length < 2) continue;
      final lon = _toFiniteDouble(coords[0]);
      final lat = _toFiniteDouble(coords[1]);
      if (lat == null ||
          lon == null ||
          lat < -90 ||
          lat > 90 ||
          lon < -180 ||
          lon > 180) {
        continue;
      }

      final properties = feature['properties'];
      if (properties is! Map<String, dynamic>) continue;
      final label = _cleanString(properties['label']);
      final name = _cleanString(properties['name']) ?? label;
      final address = label ?? name;
      if (name == null || address == null) continue;

      places.add(
        GeocodingPlace(
          name: name,
          formattedAddress: address,
          latitude: lat,
          longitude: lon,
          provider: providerId,
          attribution: attributionText,
        ),
      );
    }

    return GatewayGeocodingResult(
      places: places,
      provider: providerId,
      attribution: attributionText,
      httpStatusCode: statusCode,
    );
  }

  String? _cleanString(Object? value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  double? _toFiniteDouble(Object? value) {
    if (value is num) {
      final d = value.toDouble();
      return d.isFinite ? d : null;
    }
    return null;
  }
}
