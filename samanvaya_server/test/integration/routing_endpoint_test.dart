import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:samanvaya_server/src/generated/protocol.dart';
import 'package:samanvaya_server/src/routing/routing_endpoint.dart';
import 'package:samanvaya_server/src/routing/routing_gateway.dart';
import 'package:samanvaya_server/src/routing/routing_rate_limiter.dart';
import 'package:samanvaya_server/src/routing/routing_service.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

class _StubRoutingGateway implements RoutingGateway {
  _StubRoutingGateway({this.result});

  final GatewayRouteResult? result;
  RouteRequest? lastRequest;
  String? lastApiKey;
  String? lastLanguage;
  int callCount = 0;

  @override
  Future<GatewayRouteResult> fetchRoute({
    required RouteRequest request,
    required String apiKey,
    required String orsLanguage,
  }) async {
    callCount++;
    lastRequest = request;
    lastApiKey = apiKey;
    lastLanguage = orsLanguage;
    return result!;
  }
}

void main() {
  final origin = RoutePoint(latitude: 17.3850, longitude: 78.4867);
  final destination = RoutePoint(latitude: 17.3920, longitude: 78.4910);

  group('OpenRouteServiceRoutingGateway', () {
    test(
      'parses walking and wheelchair GeoJSON responses accurately',
      () async {
        final seenPaths = <String>[];
        String? seenAuth;
        Map<String, dynamic>? seenBody;

        final client = MockClient((request) async {
          seenPaths.add(request.url.path);
          seenAuth = request.headers['Authorization'];
          seenBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'type': 'FeatureCollection',
              'features': [
                {
                  'type': 'Feature',
                  'geometry': {
                    'type': 'LineString',
                    'coordinates': [
                      [78.4867, 17.3850],
                      [78.4890, 17.3885],
                      [78.4910, 17.3920],
                    ],
                  },
                  'properties': {
                    'summary': {'distance': 984.2, 'duration': 742.5},
                    'segments': [
                      {
                        'steps': [
                          {
                            'distance': 400.0,
                            'duration': 300.0,
                            'type': 11,
                            'name': 'Station Road',
                            'way_points': [0, 1],
                            'instruction': 'Head north on Station Road',
                          },
                          {
                            'distance': 584.2,
                            'duration': 442.5,
                            'type': 1,
                            'name': 'Park Avenue',
                            'exit_number': 2,
                            'way_points': [1, 2],
                            'instruction': 'Turn right onto Park Avenue',
                          },
                        ],
                      },
                    ],
                  },
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/geo+json'},
          );
        });

        final gateway = OpenRouteServiceRoutingGateway(httpClient: client);
        final req = RouteRequest(
          origin: origin,
          destination: destination,
          profile: RoutingProfile.wheelchair,
        );

        final result = await gateway.fetchRoute(
          request: req,
          apiKey: 'dummy-test-key',
          orsLanguage: 'en',
        );

        expect(
          seenPaths.single,
          '/openrouteservice/v2/directions/wheelchair/geojson',
        );
        expect(seenAuth, 'dummy-test-key');
        expect(seenBody?['coordinates'], [
          [78.4867, 17.3850],
          [78.4910, 17.3920],
        ]);
        expect(result.distanceMeters, 984.2);
        expect(result.durationSeconds, 742.5);
        expect(result.geometry.length, 3);
        // Verify GeoJSON [lon, lat] was flipped to RoutePoint(lat, lon).
        expect(result.geometry.first.latitude, 17.3850);
        expect(result.geometry.first.longitude, 78.4867);
        expect(result.steps.length, 2);
        expect(result.steps.first.startWayPointIndex, 0);
        expect(result.steps.first.endWayPointIndex, 1);
        expect(result.steps.first.streetName, 'Station Road');
        expect(result.steps.last.startWayPointIndex, 1);
        expect(result.steps.last.endWayPointIndex, 2);
        expect(result.steps.last.exitNumber, 2);
        expect(result.provider, 'openrouteservice');
        expect(result.attribution, contains('OpenStreetMap contributors'));
      },
    );

    test(
      'rejects invalid, out-of-bounds, and non-monotonic way_points',
      () async {
        final client = MockClient((_) async {
          return http.Response(
            jsonEncode({
              'type': 'FeatureCollection',
              'features': [
                {
                  'type': 'Feature',
                  'geometry': {
                    'type': 'LineString',
                    'coordinates': [
                      [78.4867, 17.3850],
                      [78.4890, 17.3885],
                      [78.4910, 17.3920],
                    ],
                  },
                  'properties': {
                    'summary': {'distance': 500.0, 'duration': 400.0},
                    'segments': [
                      {
                        'steps': [
                          {
                            'distance': 200.0,
                            'duration': 150.0,
                            'type': 11,
                            'name': '-',
                            'way_points': [0, 99],
                            'instruction': 'Out of bounds step',
                          },
                          {
                            'distance': 300.0,
                            'duration': 250.0,
                            'type': 1,
                            'way_points': [2, 1],
                            'instruction': 'Reversed step',
                          },
                        ],
                      },
                    ],
                  },
                },
              ],
            }),
            200,
          );
        });

        final gateway = OpenRouteServiceRoutingGateway(httpClient: client);
        final result = await gateway.fetchRoute(
          request: RouteRequest(
            origin: origin,
            destination: destination,
            profile: RoutingProfile.walking,
          ),
          apiKey: 'dummy',
          orsLanguage: 'en',
        );
        expect(result.steps.first.startWayPointIndex, isNull);
        expect(result.steps.first.endWayPointIndex, isNull);
        expect(result.steps.first.streetName, isNull);
        expect(result.steps.last.startWayPointIndex, isNull);
        expect(result.steps.last.endWayPointIndex, isNull);
      },
    );

    test(
      'rejects invalid, out-of-bounds, and non-monotonic way_points',
      () async {
        final client = MockClient((_) async {
          return http.Response(
            jsonEncode({
              'type': 'FeatureCollection',
              'features': [
                {
                  'type': 'Feature',
                  'geometry': {
                    'type': 'LineString',
                    'coordinates': [
                      [78.4867, 17.3850],
                      [78.4890, 17.3885],
                      [78.4910, 17.3920],
                    ],
                  },
                  'properties': {
                    'summary': {'distance': 500.0, 'duration': 400.0},
                    'segments': [
                      {
                        'steps': [
                          {
                            'distance': 200.0,
                            'duration': 150.0,
                            'type': 11,
                            'name': '-',
                            'way_points': [0, 99],
                            'instruction': 'Out of bounds step',
                          },
                          {
                            'distance': 300.0,
                            'duration': 250.0,
                            'type': 1,
                            'way_points': [2, 1],
                            'instruction': 'Reversed step',
                          },
                        ],
                      },
                    ],
                  },
                },
              ],
            }),
            200,
          );
        });

        final gateway = OpenRouteServiceRoutingGateway(httpClient: client);
        final result = await gateway.fetchRoute(
          request: RouteRequest(
            origin: origin,
            destination: destination,
            profile: RoutingProfile.walking,
          ),
          apiKey: 'dummy',
          orsLanguage: 'en',
        );
        expect(result.steps.first.startWayPointIndex, isNull);
        expect(result.steps.first.endWayPointIndex, isNull);
        expect(result.steps.first.streetName, isNull);
        expect(result.steps.last.startWayPointIndex, isNull);
        expect(result.steps.last.endWayPointIndex, isNull);
      },
    );

    test('maps 401, 403, 429, 500, and timeout safely without leaks', () async {
      const sentinelKey = 'SENSITIVE-SENTINEL-KEY-XYZ';
      final req = RouteRequest(
        origin: origin,
        destination: destination,
        profile: RoutingProfile.walking,
      );

      for (final status in [401, 403]) {
        final gateway = OpenRouteServiceRoutingGateway(
          httpClient: MockClient(
            (_) async => http.Response('bad key $sentinelKey', status),
          ),
        );
        await expectLater(
          () => gateway.fetchRoute(
            request: req,
            apiKey: sentinelKey,
            orsLanguage: 'en',
          ),
          throwsA(
            isA<RoutingUnavailableException>()
                .having((e) => e.reason, 'reason', 'upstream_auth')
                .having(
                  (e) => e.message.contains(sentinelKey),
                  'leaksKey',
                  false,
                ),
          ),
        );
      }

      final rateGateway = OpenRouteServiceRoutingGateway(
        httpClient: MockClient(
          (_) async => http.Response(
            'quota exceeded',
            429,
            headers: {'retry-after': '45'},
          ),
        ),
      );
      await expectLater(
        () => rateGateway.fetchRoute(
          request: req,
          apiKey: sentinelKey,
          orsLanguage: 'en',
        ),
        throwsA(
          isA<RoutingRateLimitException>().having(
            (e) => e.retryAfterSeconds,
            'retryAfterSeconds',
            45,
          ),
        ),
      );

      final serverErrGateway = OpenRouteServiceRoutingGateway(
        httpClient: MockClient(
          (_) async => http.Response('boom 17.3850 78.4867 $sentinelKey', 502),
        ),
      );
      await expectLater(
        () => serverErrGateway.fetchRoute(
          request: req,
          apiKey: sentinelKey,
          orsLanguage: 'en',
        ),
        throwsA(
          isA<RoutingUnavailableException>()
              .having((e) => e.reason, 'reason', 'upstream_error')
              .having((e) => e.message.contains('17.3850'), 'leaksLat', false)
              .having(
                (e) => e.message.contains(sentinelKey),
                'leaksKey',
                false,
              ),
        ),
      );

      final timeoutGateway = OpenRouteServiceRoutingGateway(
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return http.Response('{}', 200);
        }),
        timeout: const Duration(milliseconds: 5),
      );
      await expectLater(
        () => timeoutGateway.fetchRoute(
          request: req,
          apiKey: sentinelKey,
          orsLanguage: 'en',
        ),
        throwsA(
          isA<RoutingUnavailableException>().having(
            (e) => e.reason,
            'reason',
            'timeout',
          ),
        ),
      );
    });
  });

  group('RoutingService validation and rate limiting', () {
    test('rejects invalid, identical, and >50km coordinates', () async {
      final stub = _StubRoutingGateway();
      final service = RoutingService(gateway: stub);

      // Out of bounds
      await expectLater(
        () => service.computeRoute(
          userKey: 'u1',
          apiKey: 'dummy',
          request: RouteRequest(
            origin: RoutePoint(latitude: 99, longitude: 0),
            destination: destination,
            profile: RoutingProfile.walking,
          ),
        ),
        throwsA(isA<RoutingValidationException>()),
      );

      // NaN
      await expectLater(
        () => service.computeRoute(
          userKey: 'u1',
          apiKey: 'dummy',
          request: RouteRequest(
            origin: RoutePoint(latitude: double.nan, longitude: 0),
            destination: destination,
            profile: RoutingProfile.walking,
          ),
        ),
        throwsA(isA<RoutingValidationException>()),
      );

      // Identical points
      await expectLater(
        () => service.computeRoute(
          userKey: 'u1',
          apiKey: 'dummy',
          request: RouteRequest(
            origin: origin,
            destination: origin,
            profile: RoutingProfile.walking,
          ),
        ),
        throwsA(isA<RoutingValidationException>()),
      );

      // >50 km away
      await expectLater(
        () => service.computeRoute(
          userKey: 'u1',
          apiKey: 'dummy',
          request: RouteRequest(
            origin: origin,
            destination: RoutePoint(latitude: 18.5, longitude: 78.5),
            profile: RoutingProfile.wheelchair,
          ),
        ),
        throwsA(isA<RoutingValidationException>()),
      );
      expect(stub.callCount, 0);
    });

    test('returns unconfigured when managed secret is missing', () async {
      final stub = _StubRoutingGateway();
      final service = RoutingService(gateway: stub);
      await expectLater(
        () => service.computeRoute(
          userKey: 'u1',
          apiKey: null,
          request: RouteRequest(
            origin: origin,
            destination: destination,
            profile: RoutingProfile.walking,
          ),
        ),
        throwsA(
          isA<RoutingUnavailableException>().having(
            (e) => e.reason,
            'reason',
            'unconfigured',
          ),
        ),
      );
      expect(stub.callCount, 0);
    });

    test('enforces per-user sliding-window rate limit', () async {
      var now = DateTime.utc(2026, 12, 19, 12, 0, 0);
      final stub = _StubRoutingGateway(
        result: GatewayRouteResult(
          distanceMeters: 500,
          durationSeconds: 360,
          geometry: [origin, destination],
          steps: const [],
          provider: 'openrouteservice',
          attribution: OpenRouteServiceRoutingGateway.attributionText,
          httpStatusCode: 200,
        ),
      );
      final limiter = PerUserRoutingRateLimiter(
        maxPerMinute: 2,
        maxPerHour: 10,
        clock: () => now,
      );
      final service = RoutingService(gateway: stub, rateLimiter: limiter);
      final req = RouteRequest(
        origin: origin,
        destination: destination,
        profile: RoutingProfile.walking,
      );

      await service.computeRoute(userKey: 'u1', apiKey: 'dummy', request: req);
      await service.computeRoute(userKey: 'u1', apiKey: 'dummy', request: req);
      await expectLater(
        () =>
            service.computeRoute(userKey: 'u1', apiKey: 'dummy', request: req),
        throwsA(isA<RoutingRateLimitException>()),
      );

      // Independent user is unaffected.
      await service.computeRoute(userKey: 'u2', apiKey: 'dummy', request: req);
      expect(stub.callCount, 3);

      // After 61 seconds, u1 can request again.
      now = now.add(const Duration(seconds: 61));
      await service.computeRoute(userKey: 'u1', apiKey: 'dummy', request: req);
      expect(stub.callCount, 4);
    });

    test(
      'attaches non-certification notice to wheelchair routes only',
      () async {
        final stub = _StubRoutingGateway(
          result: GatewayRouteResult(
            distanceMeters: 500,
            durationSeconds: 420,
            geometry: [origin, destination],
            steps: const [],
            provider: 'openrouteservice',
            attribution: OpenRouteServiceRoutingGateway.attributionText,
            httpStatusCode: 200,
          ),
        );
        final service = RoutingService(gateway: stub);

        final walking = await service.computeRoute(
          userKey: 'u1',
          apiKey: 'dummy',
          request: RouteRequest(
            origin: origin,
            destination: destination,
            profile: RoutingProfile.walking,
          ),
        );
        expect(walking.accessibilityNotice, isNull);

        final wheelchair = await service.computeRoute(
          userKey: 'u1',
          apiKey: 'dummy',
          request: RouteRequest(
            origin: origin,
            destination: destination,
            profile: RoutingProfile.wheelchair,
            language: 'en-IN',
          ),
        );
        expect(stub.lastLanguage, 'en');
        expect(
          wheelchair.accessibilityNotice,
          contains('Not certified accessible'),
        );
      },
    );
  });

  withServerpod('Given RoutingEndpoint', (sessionBuilder, endpoints) {
    late TestSessionBuilder authed;
    late TestSessionBuilder unauthed;
    late _StubRoutingGateway stub;

    setUp(() async {
      final session = sessionBuilder.build();
      final user = await AuthUser.db.insertRow(
        session,
        AuthUser(scopeNames: const {}),
      );
      authed = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          user.id!.uuid,
          const {},
        ),
      );
      unauthed = sessionBuilder.copyWith(
        authentication: AuthenticationOverride.unauthenticated(),
      );
      stub = _StubRoutingGateway(
        result: GatewayRouteResult(
          distanceMeters: 800,
          durationSeconds: 600,
          geometry: [origin, destination],
          steps: [
            RouteStep(
              instruction: 'Proceed straight',
              distanceMeters: 800,
              durationSeconds: 600,
              maneuverType: 11,
            ),
          ],
          provider: 'openrouteservice',
          attribution: OpenRouteServiceRoutingGateway.attributionText,
          httpStatusCode: 200,
        ),
      );
      RoutingEndpoint.setTestService(RoutingService(gateway: stub));
    });

    tearDown(() {
      RoutingEndpoint.setTestService(null);
    });

    test('rejects unauthenticated callers', () async {
      await expectLater(
        endpoints.routing.computeRoute(
          unauthed,
          RouteRequest(
            origin: origin,
            destination: destination,
            profile: RoutingProfile.walking,
          ),
        ),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      expect(stub.callCount, 0);
    });

    test('returns unconfigured cleanly when server secret is absent', () async {
      await expectLater(
        endpoints.routing.computeRoute(
          authed,
          RouteRequest(
            origin: origin,
            destination: destination,
            profile: RoutingProfile.wheelchair,
          ),
        ),
        throwsA(
          isA<RoutingUnavailableException>().having(
            (e) => e.reason,
            'reason',
            'unconfigured',
          ),
        ),
      );
    });
  });
}
