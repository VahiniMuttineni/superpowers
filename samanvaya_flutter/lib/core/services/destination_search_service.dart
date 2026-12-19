import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:samanvaya_client/samanvaya_client.dart' as sp;
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import 'routing_service.dart';

/// Single geocoding candidate returned by a [DestinationSearchService].
///
/// Ephemeral in memory; do NOT persist search history or precise destination
/// coordinates by default.
@immutable
class DestinationResult {
  const DestinationResult({
    required this.displayName,
    required this.coordinate,
    required this.provider,
    required this.attribution,
    this.isMockData = false,
  });

  final String displayName;
  final GeoCoordinate coordinate;
  final String provider;
  final String attribution;
  final bool isMockData;
}

/// Safe, user-facing exception thrown by [DestinationSearchService].
class DestinationSearchException implements Exception {
  const DestinationSearchException({
    required this.reason,
    required this.message,
  });

  final String reason;
  final String message;

  @override
  String toString() => 'DestinationSearchException($reason): $message';
}

/// Replaceable contract for explicit destination geocoding searches.
///
/// IMPORTANT: Do NOT invoke [search] on every keystroke (no autocomplete)
/// against public Nominatim servers; call only on explicit user submission.
abstract interface class DestinationSearchService {
  /// Provider attribution text that must be visibly displayed with results.
  String get attribution;

  Future<List<DestinationResult>> search(String query, {int limit = 5});
}

/// Public Nominatim implementation for low-volume, explicit-submit searches:
/// - Explicit search submissions only (no autocomplete/type-ahead).
/// - Descriptive `User-Agent` header (NOTE: ignored by web browsers — custom
///   `User-Agent` headers cannot be set from Flutter Web).
/// - Per-instance minimum spacing (`>= 1100 ms`); NOTE: does NOT enforce
///   OSMF's application-wide `<= 1 req/s` limit across multiple concurrent
///   users/devices. Do NOT rely on direct public Nominatim for production
///   traffic — proxy server-side with a global limiter, switch to
///   OpenRouteService (Pelias), or self-host Nominatim.
/// - In-memory TTL caching (no bulk prefetching, no disk persistence).
/// - Mandatory `© OpenStreetMap contributors` attribution.
///
/// Callers injecting a custom [httpClient] are responsible for closing it.
class NominatimDestinationSearchService implements DestinationSearchService {
  NominatimDestinationSearchService({
    http.Client? httpClient,
    required this.userAgent,
    this.baseUri,
    this.timeout = const Duration(seconds: 8),
    this.minInterval = const Duration(milliseconds: 1100),
    this.cacheTtl = const Duration(minutes: 15),
    DateTime Function()? clock,
  }) : _httpClient = httpClient ?? http.Client(),
       _clock = clock ?? DateTime.now;

  static const String providerId = 'nominatim';
  static const String osmAttribution = '© OpenStreetMap contributors';
  static const String _defaultBase = 'https://nominatim.openstreetmap.org';
  static const int minQueryLength = 3;
  static const int maxCacheEntries = 50;

  final http.Client _httpClient;

  /// Descriptive application identifier with contact info, e.g.:
  /// `Samanvaya/1.0 (accessibility app; contact@example.com)`.
  final String userAgent;
  final Uri? baseUri;
  final Duration timeout;
  final Duration minInterval;
  final Duration cacheTtl;
  final DateTime Function() _clock;

  final Map<String, _CachedSearch> _cache = <String, _CachedSearch>{};
  DateTime? _lastRequestAt;

  @override
  String get attribution => osmAttribution;

  @override
  Future<List<DestinationResult>> search(String query, {int limit = 5}) async {
    final normalized = query.trim();
    if (normalized.length < minQueryLength) {
      throw const DestinationSearchException(
        reason: 'invalid_query',
        message: 'Enter at least 3 characters before searching.',
      );
    }
    final safeLimit = limit.clamp(1, 5);
    final cacheKey = '$safeLimit:${normalized.toLowerCase()}';
    final now = _clock();

    final cached = _cache[cacheKey];
    if (cached != null && now.difference(cached.storedAt) < cacheTtl) {
      return cached.results;
    }

    final last = _lastRequestAt;
    if (last != null && now.difference(last) < minInterval) {
      throw const DestinationSearchException(
        reason: 'rate_limited',
        message: 'Please wait a moment before submitting another search.',
      );
    }
    _lastRequestAt = now;

    final root = baseUri ?? Uri.parse(_defaultBase);
    final uri = root.replace(
      path: '/search',
      queryParameters: <String, String>{
        'q': normalized,
        'format': 'jsonv2',
        'limit': '$safeLimit',
        'addressdetails': '0',
      },
    );

    final http.Response response;
    try {
      response = await _httpClient
          .get(
            uri,
            headers: <String, String>{
              'User-Agent': userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const DestinationSearchException(
        reason: 'timeout',
        message: 'Destination search timed out. Please retry.',
      );
    } catch (_) {
      throw const DestinationSearchException(
        reason: 'network_error',
        message: 'Could not reach destination search. Please retry.',
      );
    }

    if (response.statusCode == 429) {
      throw const DestinationSearchException(
        reason: 'rate_limited',
        message: 'Search service is busy. Please wait before retrying.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw const DestinationSearchException(
        reason: 'upstream_error',
        message: 'Destination search is temporarily unavailable.',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const DestinationSearchException(
        reason: 'invalid_response',
        message: 'Destination search returned an unreadable response.',
      );
    }
    if (decoded is! List<dynamic>) {
      throw const DestinationSearchException(
        reason: 'invalid_response',
        message: 'Destination search returned an unexpected format.',
      );
    }

    final results = <DestinationResult>[];
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) continue;
      final displayName = entry['display_name'];
      final lat = double.tryParse('${entry['lat']}');
      final lon = double.tryParse('${entry['lon']}');
      if (displayName is String &&
          displayName.trim().isNotEmpty &&
          lat != null &&
          lon != null) {
        final coord = GeoCoordinate(latitude: lat, longitude: lon);
        if (coord.isValid) {
          results.add(
            DestinationResult(
              displayName: displayName.trim(),
              coordinate: coord,
              provider: providerId,
              attribution: osmAttribution,
            ),
          );
        }
      }
    }

    if (_cache.length >= maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[cacheKey] = _CachedSearch(storedAt: now, results: results);
    return List<DestinationResult>.unmodifiable(results);
  }
}

class _CachedSearch {
  const _CachedSearch({required this.storedAt, required this.results});

  final DateTime storedAt;
  final List<DestinationResult> results;
}

/// Thin RPC adapter over `client.geocoding` for deterministic unit testing.
abstract interface class GeocodingRpcGateway {
  Future<sp.GeocodingSearchResponse> searchPlaces(
    sp.GeocodingSearchRequest request,
  );
}

/// Production [GeocodingRpcGateway] forwarding to the generated Serverpod
/// client.
class ClientGeocodingRpcGateway implements GeocodingRpcGateway {
  const ClientGeocodingRpcGateway(this._client);

  final sp.Client _client;

  @override
  Future<sp.GeocodingSearchResponse> searchPlaces(
    sp.GeocodingSearchRequest request,
  ) => _client.geocoding.searchPlaces(request);
}

/// Serverpod-backed [DestinationSearchService] using OpenRouteService Pelias
/// strictly through the authenticated backend endpoint.
///
/// Never exposes API keys to Flutter and never falls back to mocks or public
/// Nominatim on failure.
class ServerpodDestinationSearchService implements DestinationSearchService {
  ServerpodDestinationSearchService({
    required this._gateway,
    required this._isAuthenticatedProvider,
    this.focusLocationProvider,
  });

  factory ServerpodDestinationSearchService.fromClient({
    required sp.Client client,
    GeoCoordinate? Function()? focusLocationProvider,
  }) {
    return ServerpodDestinationSearchService(
      gateway: ClientGeocodingRpcGateway(client),
      isAuthenticatedProvider: () => client.auth.isAuthenticated,
      focusLocationProvider: focusLocationProvider,
    );
  }

  static const String orsAttribution =
      '© openrouteservice by HeiGIT | Data from OpenStreetMap contributors';

  final GeocodingRpcGateway _gateway;
  final bool Function() _isAuthenticatedProvider;
  final GeoCoordinate? Function()? focusLocationProvider;

  @override
  String get attribution => orsAttribution;

  @override
  Future<List<DestinationResult>> search(String query, {int limit = 5}) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      throw const DestinationSearchException(
        reason: 'invalid_query',
        message: 'Enter at least 3 characters before searching.',
      );
    }
    if (!_isAuthenticatedProvider()) {
      throw const DestinationSearchException(
        reason: 'auth_required',
        message: 'Sign in to search live destinations.',
      );
    }

    final focus = focusLocationProvider?.call();
    final request = sp.GeocodingSearchRequest(
      query: trimmed,
      limit: limit.clamp(1, 5),
      focusLatitude: (focus != null && focus.isValid) ? focus.latitude : null,
      focusLongitude: (focus != null && focus.isValid) ? focus.longitude : null,
    );

    try {
      final response = await _gateway.searchPlaces(request);
      return response.places
          .map(
            (place) => DestinationResult(
              displayName: place.formattedAddress.isNotEmpty
                  ? place.formattedAddress
                  : place.name,
              coordinate: GeoCoordinate(
                latitude: place.latitude,
                longitude: place.longitude,
              ),
              provider: place.provider,
              attribution: place.attribution,
              isMockData: false,
            ),
          )
          .toList(growable: false);
    } on sp.GeocodingValidationException catch (e) {
      throw DestinationSearchException(
        reason: 'invalid_query',
        message: e.message,
      );
    } on sp.GeocodingRateLimitException catch (e) {
      throw DestinationSearchException(
        reason: 'rate_limited',
        message: '${e.message} Retry in ${e.retryAfterSeconds}s.',
      );
    } on sp.GeocodingUnavailableException catch (e) {
      throw DestinationSearchException(reason: e.reason, message: e.message);
    } catch (_) {
      throw const DestinationSearchException(
        reason: 'network_error',
        message: 'Could not reach destination search. Please try again.',
      );
    }
  }
}

/// Deterministic mock [DestinationSearchService] for tests and offline UI dev.
class MockDestinationSearchService implements DestinationSearchService {
  MockDestinationSearchService({this.results, this.errorToThrow});

  final List<DestinationResult>? results;
  final Object? errorToThrow;

  int callCount = 0;

  @override
  String get attribution => 'Mock search fixture (testing only)';

  @override
  Future<List<DestinationResult>> search(String query, {int limit = 5}) async {
    callCount++;
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      throw const DestinationSearchException(
        reason: 'invalid_query',
        message: 'Enter at least 3 characters before searching.',
      );
    }
    final err = errorToThrow;
    if (err != null) {
      throw err;
    }
    final fixture =
        results ??
        const <DestinationResult>[
          DestinationResult(
            displayName: 'Mock Central Transit Stop',
            coordinate: GeoCoordinate(latitude: 17.3850, longitude: 78.4867),
            provider: 'mock',
            attribution: 'Mock search fixture (testing only)',
            isMockData: true,
          ),
        ];
    return List<DestinationResult>.unmodifiable(
      fixture.take(limit.clamp(1, 5)),
    );
  }
}
