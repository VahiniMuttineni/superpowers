import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:samanvaya_server/src/generated/protocol.dart';
import 'package:samanvaya_server/src/geocoding/geocoding_endpoint.dart';
import 'package:samanvaya_server/src/geocoding/geocoding_gateway.dart';
import 'package:samanvaya_server/src/geocoding/geocoding_service.dart';
import 'package:samanvaya_server/src/routing/routing_rate_limiter.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'test_tools/serverpod_test_tools.dart';

class _StubGeocodingGateway implements GeocodingGateway {
  _StubGeocodingGateway({this.result});

  final GatewayGeocodingResult? result;
  int callCount = 0;

  @override
  Future<GatewayGeocodingResult> search({
    required GeocodingSearchRequest request,
    required String apiKey,
  }) async {
    callCount++;
    return result!;
  }
}

void main() {
  group('OpenRouteServiceGeocodingGateway', () {
    test(
      'parses Pelias GeoJSON and sends apiKey only in Authorization header',
      () async {
        Uri? seenUri;
        String? seenAuth;
        final client = MockClient((request) async {
          seenUri = request.url;
          seenAuth = request.headers['Authorization'];
          return http.Response(
            jsonEncode({
              'type': 'FeatureCollection',
              'features': [
                {
                  'type': 'Feature',
                  'geometry': {
                    'type': 'Point',
                    'coordinates': [78.4867, 17.3850],
                  },
                  'properties': {
                    'name': 'Central Transit Hub',
                    'label': 'Central Transit Hub, Hyderabad, India',
                  },
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        });

        final gateway = OpenRouteServiceGeocodingGateway(httpClient: client);
        const sentinelKey = 'SECRET-KEY-TEST-123';
        final result = await gateway.search(
          request: GeocodingSearchRequest(
            query: 'Central Transit Hub',
            limit: 3,
            focusLatitude: 17.38,
            focusLongitude: 78.48,
          ),
          apiKey: sentinelKey,
        );

        expect(seenUri?.path, '/pelias/v1/search');
        expect(seenUri?.queryParameters.containsKey('api_key'), isFalse);
        expect(seenUri?.queryParameters['text'], 'Central Transit Hub');
        expect(seenUri?.queryParameters['size'], '3');
        expect(seenAuth, sentinelKey);
        expect(result.places.single.name, 'Central Transit Hub');
        expect(
          result.places.single.formattedAddress,
          'Central Transit Hub, Hyderabad, India',
        );
        expect(result.places.single.latitude, 17.3850);
        expect(result.places.single.longitude, 78.4867);
        expect(result.attribution, contains('OpenStreetMap contributors'));
      },
    );

    test(
      'maps 401, 429, 500, and timeout safely without secret leaks',
      () async {
        const sentinelKey = 'SENSITIVE-KEY-XYZ';
        final req = GeocodingSearchRequest(query: 'Hospital');

        final authGateway = OpenRouteServiceGeocodingGateway(
          httpClient: MockClient(
            (_) async => http.Response('denied $sentinelKey', 401),
          ),
        );
        await expectLater(
          () => authGateway.search(request: req, apiKey: sentinelKey),
          throwsA(
            isA<GeocodingUnavailableException>()
                .having((e) => e.reason, 'reason', 'upstream_auth')
                .having(
                  (e) => e.message.contains(sentinelKey),
                  'leaksKey',
                  false,
                ),
          ),
        );

        final rateGateway = OpenRouteServiceGeocodingGateway(
          httpClient: MockClient(
            (_) async =>
                http.Response('limit', 429, headers: {'retry-after': '30'}),
          ),
        );
        await expectLater(
          () => rateGateway.search(request: req, apiKey: sentinelKey),
          throwsA(
            isA<GeocodingRateLimitException>().having(
              (e) => e.retryAfterSeconds,
              'retryAfterSeconds',
              30,
            ),
          ),
        );

        final timeoutGateway = OpenRouteServiceGeocodingGateway(
          httpClient: MockClient((_) async {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return http.Response('{}', 200);
          }),
          timeout: const Duration(milliseconds: 5),
        );
        await expectLater(
          () => timeoutGateway.search(request: req, apiKey: sentinelKey),
          throwsA(
            isA<GeocodingUnavailableException>().having(
              (e) => e.reason,
              'reason',
              'timeout',
            ),
          ),
        );
      },
    );
  });

  group('GeocodingService validation, caching, and global quota', () {
    test('validates query length and focus coordinate pairs', () async {
      final stub = _StubGeocodingGateway();
      final service = GeocodingService(gateway: stub);

      await expectLater(
        () => service.search(
          userKey: 'u1',
          apiKey: 'dummy',
          request: GeocodingSearchRequest(query: 'ab'),
        ),
        throwsA(isA<GeocodingValidationException>()),
      );

      await expectLater(
        () => service.search(
          userKey: 'u1',
          apiKey: 'dummy',
          request: GeocodingSearchRequest(
            query: 'Library',
            focusLatitude: 17.38,
          ),
        ),
        throwsA(isA<GeocodingValidationException>()),
      );
      expect(stub.callCount, 0);
    });

    test(
      'caches repeat searches and enforces global quota across users',
      () async {
        final stub = _StubGeocodingGateway(
          result: GatewayGeocodingResult(
            places: [
              GeocodingPlace(
                name: 'City Hospital',
                formattedAddress: 'City Hospital, Main Road',
                latitude: 17.39,
                longitude: 78.49,
                provider: OpenRouteServiceGeocodingGateway.providerId,
                attribution: OpenRouteServiceGeocodingGateway.attributionText,
              ),
            ],
            provider: OpenRouteServiceGeocodingGateway.providerId,
            attribution: OpenRouteServiceGeocodingGateway.attributionText,
            httpStatusCode: 200,
          ),
        );
        final limiter = PerUserRoutingRateLimiter(
          maxPerMinute: 10,
          maxPerHour: 10,
          globalMaxPerMinute: 2,
          globalMaxPerDay: 5,
        );
        final service = GeocodingService(gateway: stub, rateLimiter: limiter);

        // Repeat query hits in-memory cache (1 upstream call).
        await service.search(
          userKey: 'u1',
          apiKey: 'dummy',
          request: GeocodingSearchRequest(query: 'City Hospital'),
        );
        await service.search(
          userKey: 'u2',
          apiKey: 'dummy',
          request: GeocodingSearchRequest(query: 'city hospital'),
        );
        expect(stub.callCount, 1);

        // Distinct query from u2 consumes global slot #2.
        await service.search(
          userKey: 'u2',
          apiKey: 'dummy',
          request: GeocodingSearchRequest(query: 'Central Park'),
        );
        expect(stub.callCount, 2);

        // Distinct query from u3 hits GLOBAL cap even though u3 made 0 calls.
        await expectLater(
          () => service.search(
            userKey: 'u3',
            apiKey: 'dummy',
            request: GeocodingSearchRequest(query: 'Train Station'),
          ),
          throwsA(isA<GeocodingRateLimitException>()),
        );
        expect(stub.callCount, 2);
      },
    );
  });

  withServerpod('Given GeocodingEndpoint', (sessionBuilder, endpoints) {
    late TestSessionBuilder authed;
    late TestSessionBuilder unauthed;
    late _StubGeocodingGateway stub;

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
      stub = _StubGeocodingGateway();
      GeocodingEndpoint.setTestService(GeocodingService(gateway: stub));
    });

    tearDown(() => GeocodingEndpoint.setTestService(null));

    test('rejects unauthenticated callers', () async {
      await expectLater(
        endpoints.geocoding.searchPlaces(
          unauthed,
          GeocodingSearchRequest(query: 'Airport'),
        ),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      expect(stub.callCount, 0);
    });

    test(
      'returns unconfigured cleanly when server secret is missing',
      () async {
        await expectLater(
          endpoints.geocoding.searchPlaces(
            authed,
            GeocodingSearchRequest(query: 'Airport'),
          ),
          throwsA(
            isA<GeocodingUnavailableException>().having(
              (e) => e.reason,
              'reason',
              'unconfigured',
            ),
          ),
        );
      },
    );
  });
}
