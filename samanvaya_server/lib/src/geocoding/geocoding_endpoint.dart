import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

import '../generated/protocol.dart';
import '../routing/routing_endpoint.dart';
import 'geocoding_gateway.dart';
import 'geocoding_service.dart';

/// Authenticated RPC endpoint for explicit destination search using
/// OpenRouteService Pelias (`/geocode/search`).
///
/// Security & privacy invariants:
/// - Requires authentication (`requireLogin => true`).
/// - Reuses server-side managed secret `openRouteServiceApiKey`.
/// - Never persists search queries, coordinates, or results in PostgreSQL.
/// - Never logs search queries, coordinates, API keys, or upstream payloads.
/// - Uses per-user AND per-process global quota limits (documenting that
///   multi-instance deployments need a distributed backing store).
class GeocodingEndpoint extends Endpoint {
  static GeocodingService _defaultService = GeocodingService(
    gateway: OpenRouteServiceGeocodingGateway(),
  );

  /// Replaces the backing [GeocodingService] during tests only.
  @doNotGenerate
  static void setTestService(GeocodingService? service) {
    _defaultService =
        service ??
        GeocodingService(gateway: OpenRouteServiceGeocodingGateway());
  }

  @override
  bool get requireLogin => true;

  /// Performs an explicit destination search (no keystroke autocomplete).
  Future<GeocodingSearchResponse> searchPlaces(
    Session session,
    GeocodingSearchRequest request,
  ) async {
    final authUserId = _requireAuthUserId(session);
    final apiKey = session.passwords[RoutingEndpoint.apiKeyPasswordName];
    final startedAt = DateTime.now().toUtc();

    try {
      final response = await _defaultService.search(
        userKey: authUserId.uuid,
        request: request,
        apiKey: apiKey,
      );
      final elapsedMs = DateTime.now()
          .toUtc()
          .difference(startedAt)
          .inMilliseconds;
      // Log only opaque operational metrics (zero query text or coordinates).
      session.log(
        'geocoding.searchPlaces ok count=${response.places.length} '
        'provider=${response.provider} elapsedMs=$elapsedMs',
      );
      return response;
    } on GeocodingValidationException catch (e) {
      session.log(
        'geocoding.searchPlaces validation_error field=${e.field}',
        level: LogLevel.info,
      );
      rethrow;
    } on GeocodingRateLimitException {
      session.log(
        'geocoding.searchPlaces rate_limited',
        level: LogLevel.warning,
      );
      rethrow;
    } on GeocodingUnavailableException catch (e) {
      session.log(
        'geocoding.searchPlaces unavailable reason=${e.reason}',
        level: LogLevel.warning,
      );
      rethrow;
    }
  }

  UuidValue _requireAuthUserId(Session session) {
    final authInfo = session.authenticated;
    if (authInfo == null) {
      throw StateError('Authentication is required for geocoding requests.');
    }
    return authInfo.authUserId;
  }
}
