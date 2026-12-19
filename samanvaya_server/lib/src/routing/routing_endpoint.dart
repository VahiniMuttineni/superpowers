import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

import '../generated/protocol.dart';
import 'routing_gateway.dart';
import 'routing_rate_limiter.dart';
import 'routing_service.dart';

/// Authenticated RPC endpoint for pedestrian and wheelchair-oriented routing.
///
/// Security & privacy invariants:
/// - Requires authentication (`requireLogin => true`) to protect the shared
///   routing quota.
/// - Reads `openRouteServiceApiKey` exclusively from server-side managed
///   secrets (`session.passwords['openRouteServiceApiKey']` /
///   `SERVERPOD_PASSWORD_openRouteServiceApiKey`).
/// - Never persists GPS coordinates, destinations, or route history.
/// - Never logs raw coordinates, destinations, API keys, or upstream payloads.
///   Framework-level `serverpod_session_log` records only endpoint/method/user/
///   timing metadata — do NOT log `request` arguments here.
class RoutingEndpoint extends Endpoint {
  /// Managed secret key name in `passwords.yaml` / Serverpod Cloud secrets
  /// (`SERVERPOD_PASSWORD_openRouteServiceApiKey`).
  static const String apiKeyPasswordName = 'openRouteServiceApiKey';

  static RoutingService _defaultService = RoutingService(
    gateway: OpenRouteServiceRoutingGateway(),
    rateLimiter: PerUserRoutingRateLimiter(),
  );

  /// Replaces the backing [RoutingService] during tests only.
  @doNotGenerate
  static void setTestService(RoutingService? service) {
    _defaultService =
        service ??
        RoutingService(
          gateway: OpenRouteServiceRoutingGateway(),
          rateLimiter: PerUserRoutingRateLimiter(),
        );
  }

  @override
  bool get requireLogin => true;

  /// Computes an ephemeral walking or wheelchair-oriented route between
  /// `request.origin` and `request.destination`.
  Future<RouteResponse> computeRoute(
    Session session,
    RouteRequest request,
  ) async {
    final authUserId = _requireAuthUserId(session);
    final apiKey = session.passwords[apiKeyPasswordName];
    final startedAt = DateTime.now().toUtc();

    try {
      final response = await _defaultService.computeRoute(
        userKey: authUserId.uuid,
        request: request,
        apiKey: apiKey,
      );
      final elapsedMs = DateTime.now()
          .toUtc()
          .difference(startedAt)
          .inMilliseconds;
      // Log only opaque operational metrics (zero coordinates, keys, or text).
      session.log(
        'routing.computeRoute ok profile=${request.profile.name} '
        'provider=${response.provider} elapsedMs=$elapsedMs',
      );
      return response;
    } on RoutingValidationException catch (e) {
      session.log(
        'routing.computeRoute validation_error field=${e.field}',
        level: LogLevel.info,
      );
      rethrow;
    } on RoutingRateLimitException {
      session.log(
        'routing.computeRoute rate_limited profile=${request.profile.name}',
        level: LogLevel.warning,
      );
      rethrow;
    } on RoutingUnavailableException catch (e) {
      session.log(
        'routing.computeRoute unavailable reason=${e.reason} '
        'profile=${request.profile.name}',
        level: LogLevel.warning,
      );
      rethrow;
    }
  }

  UuidValue _requireAuthUserId(Session session) {
    final authInfo = session.authenticated;
    if (authInfo == null) {
      throw StateError('Authentication is required for routing requests.');
    }
    return authInfo.authUserId;
  }
}
