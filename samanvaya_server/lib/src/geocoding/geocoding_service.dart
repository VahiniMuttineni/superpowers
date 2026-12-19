import '../generated/protocol.dart';
import '../routing/routing_rate_limiter.dart';
import 'geocoding_gateway.dart';

/// Server-side orchestration for explicit destination search.
///
/// Enforces validation, bounded ephemeral in-memory caching, per-user AND
/// global per-process quota limits (buffered below ORS Pelias free tier:
/// 1,000 req/day), and secret presence without persisting or logging queries.
class GeocodingService {
  GeocodingService({
    required this.gateway,
    PerUserRoutingRateLimiter? rateLimiter,
    this.cacheTtl = const Duration(minutes: 15),
    this.maxCacheEntries = 100,
    DateTime Function()? clock,
  }) : rateLimiter =
           rateLimiter ??
           PerUserRoutingRateLimiter(
             maxPerMinute: defaultMaxPerMinute,
             maxPerHour: defaultMaxPerHour,
             globalMaxPerMinute: defaultGlobalMaxPerMinute,
             globalMaxPerDay: defaultGlobalMaxPerDay,
             clock: clock,
           ),
       _clock = clock ?? (() => DateTime.now().toUtc());

  static const int minQueryLength = 3;
  static const int maxQueryLength = 160;
  static const int defaultMaxPerMinute = 10;
  static const int defaultMaxPerHour = 60;
  static const int defaultGlobalMaxPerMinute = 30;
  static const int defaultGlobalMaxPerDay = 900;

  final GeocodingGateway gateway;
  final PerUserRoutingRateLimiter rateLimiter;
  final Duration cacheTtl;
  final int maxCacheEntries;
  final DateTime Function() _clock;

  final Map<String, _CachedGeocoding> _cache = {};

  /// Validates [request], checks ephemeral cache & quotas, and searches.
  Future<GeocodingSearchResponse> search({
    required String userKey,
    required GeocodingSearchRequest request,
    required String? apiKey,
  }) async {
    final trimmedQuery = request.query.trim();
    if (trimmedQuery.length < minQueryLength ||
        trimmedQuery.length > maxQueryLength) {
      throw GeocodingValidationException(
        field: 'query',
        message: 'Search query must be between 3 and 160 characters.',
      );
    }

    final safeLimit = request.limit.clamp(1, 5);
    final hasLat = request.focusLatitude != null;
    final hasLon = request.focusLongitude != null;
    if (hasLat != hasLon) {
      throw GeocodingValidationException(
        field: 'focus',
        message: 'Provide both focus latitude and longitude or neither.',
      );
    }
    if (hasLat && hasLon) {
      final lat = request.focusLatitude!;
      final lon = request.focusLongitude!;
      if (!lat.isFinite ||
          !lon.isFinite ||
          lat < -90 ||
          lat > 90 ||
          lon < -180 ||
          lon > 180) {
        throw GeocodingValidationException(
          field: 'focus',
          message: 'Focus coordinates must be finite values in valid bounds.',
        );
      }
    }

    final trimmedKey = apiKey?.trim();
    if (trimmedKey == null || trimmedKey.isEmpty) {
      throw GeocodingUnavailableException(
        reason: 'unconfigured',
        message: 'Destination search is not yet configured on this server.',
      );
    }

    final normalizedQuery = trimmedQuery.toLowerCase();
    final focusBucket = hasLat
        ? '${request.focusLatitude!.toStringAsFixed(2)},${request.focusLongitude!.toStringAsFixed(2)}'
        : 'none';
    final cacheKey = '$safeLimit:$focusBucket:$normalizedQuery';
    final now = _clock().toUtc();

    final cached = _cache[cacheKey];
    if (cached != null && now.difference(cached.storedAt) < cacheTtl) {
      return cached.response;
    }

    final decision = rateLimiter.acquire(userKey);
    if (!decision.allowed) {
      throw GeocodingRateLimitException(
        retryAfterSeconds: decision.retryAfterSeconds,
        message: 'Too many search requests. Please wait before trying again.',
      );
    }

    final normalizedRequest = GeocodingSearchRequest(
      query: trimmedQuery,
      limit: safeLimit,
      focusLatitude: request.focusLatitude,
      focusLongitude: request.focusLongitude,
    );
    final result = await gateway.search(
      request: normalizedRequest,
      apiKey: trimmedKey,
    );

    final response = GeocodingSearchResponse(
      places: result.places,
      provider: result.provider,
      attribution: result.attribution,
    );

    if (_cache.length >= maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[cacheKey] = _CachedGeocoding(storedAt: now, response: response);
    return response;
  }
}

class _CachedGeocoding {
  const _CachedGeocoding({required this.storedAt, required this.response});

  final DateTime storedAt;
  final GeocodingSearchResponse response;
}
