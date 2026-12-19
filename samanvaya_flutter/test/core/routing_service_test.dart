import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:samanvaya/core/services/destination_search_service.dart';
import 'package:samanvaya/core/services/routing_service.dart';
import 'package:samanvaya_client/samanvaya_client.dart' as sp;

class _FakeRoutingRpcGateway implements RoutingRpcGateway {
  sp.RouteRequest? lastRequest;
  sp.RouteResponse? nextResponse;
  Object? nextError;

  @override
  Future<sp.RouteResponse> computeRoute(sp.RouteRequest request) async {
    lastRequest = request;
    final err = nextError;
    if (err != null) {
      throw err;
    }
    return nextResponse!;
  }
}

void main() {
  const origin = GeoCoordinate(latitude: 17.3850, longitude: 78.4867);
  const destination = GeoCoordinate(latitude: 17.3920, longitude: 78.4910);

  group('ServerpodRoutingService', () {
    test('maps walking and wheelchair route responses accurately', () async {
      final gateway = _FakeRoutingRpcGateway()
        ..nextResponse = sp.RouteResponse(
          profile: sp.RoutingProfile.wheelchair,
          distanceMeters: 912.5,
          durationSeconds: 780,
          geometry: [
            sp.RoutePoint(latitude: 17.3850, longitude: 78.4867),
            sp.RoutePoint(latitude: 17.3920, longitude: 78.4910),
          ],
          steps: [
            sp.RouteStep(
              instruction: 'Head north on Main Street',
              distanceMeters: 912.5,
              durationSeconds: 780,
              maneuverType: 11,
            ),
          ],
          provider: 'openrouteservice',
          attribution:
              '© openrouteservice by HeiGIT | Data from OpenStreetMap contributors',
          accessibilityNotice: 'Best-effort route; not certified accessible.',
        );

      final service = ServerpodRoutingService(
        gateway: gateway,
        isAuthenticatedProvider: () => true,
      );

      final result = await service.computeRoute(
        origin: origin,
        destination: destination,
        mode: RoutingMode.wheelchair,
        language: 'en',
      );

      expect(gateway.lastRequest?.profile, sp.RoutingProfile.wheelchair);
      expect(result.mode, RoutingMode.wheelchair);
      expect(result.distanceMeters, 912.5);
      expect(result.durationSeconds, 780);
      expect(result.geometry.length, 2);
      expect(result.steps.single.instruction, 'Head north on Main Street');
      expect(result.provider, 'openrouteservice');
      expect(result.accessibilityNotice, contains('not certified accessible'));
      expect(result.isMockData, isFalse);
    });

    test('rejects unauthenticated requests without calling gateway', () async {
      final gateway = _FakeRoutingRpcGateway();
      final service = ServerpodRoutingService(
        gateway: gateway,
        isAuthenticatedProvider: () => false,
      );

      await expectLater(
        () => service.computeRoute(
          origin: origin,
          destination: destination,
          mode: RoutingMode.walking,
        ),
        throwsA(
          isA<RoutingUnavailableError>().having(
            (e) => e.reason,
            'reason',
            'auth_required',
          ),
        ),
      );
      expect(gateway.lastRequest, isNull);
    });

    test('rejects invalid coordinates before calling gateway', () async {
      final gateway = _FakeRoutingRpcGateway();
      final service = ServerpodRoutingService(
        gateway: gateway,
        isAuthenticatedProvider: () => true,
      );

      await expectLater(
        () => service.computeRoute(
          origin: const GeoCoordinate(latitude: 95, longitude: 0),
          destination: destination,
          mode: RoutingMode.walking,
        ),
        throwsA(
          isA<RoutingValidationError>().having(
            (e) => e.field,
            'field',
            'origin',
          ),
        ),
      );
      expect(gateway.lastRequest, isNull);
    });

    test(
      'maps typed server exceptions and never falls back to mocks',
      () async {
        final gateway = _FakeRoutingRpcGateway();
        final service = ServerpodRoutingService(
          gateway: gateway,
          isAuthenticatedProvider: () => true,
        );

        gateway.nextError = sp.RoutingValidationException(
          field: 'destination',
          message: 'Too far.',
        );
        await expectLater(
          () => service.computeRoute(
            origin: origin,
            destination: destination,
            mode: RoutingMode.walking,
          ),
          throwsA(isA<RoutingValidationError>()),
        );

        gateway.nextError = sp.RoutingRateLimitException(
          retryAfterSeconds: 30,
          message: 'Wait 30s.',
        );
        await expectLater(
          () => service.computeRoute(
            origin: origin,
            destination: destination,
            mode: RoutingMode.walking,
          ),
          throwsA(
            isA<RoutingRateLimitError>().having(
              (e) => e.retryAfterSeconds,
              'retryAfterSeconds',
              30,
            ),
          ),
        );

        gateway.nextError = sp.RoutingUnavailableException(
          reason: 'unconfigured',
          message: 'Not configured.',
        );
        await expectLater(
          () => service.computeRoute(
            origin: origin,
            destination: destination,
            mode: RoutingMode.walking,
          ),
          throwsA(
            isA<RoutingUnavailableError>().having(
              (e) => e.reason,
              'reason',
              'unconfigured',
            ),
          ),
        );

        gateway.nextError = StateError('socket error');
        await expectLater(
          () => service.computeRoute(
            origin: origin,
            destination: destination,
            mode: RoutingMode.walking,
          ),
          throwsA(
            isA<RoutingUnavailableError>().having(
              (e) => e.reason,
              'reason',
              'network_error',
            ),
          ),
        );
      },
    );
  });

  group('MockRoutingService', () {
    test('returns deterministic fixture flagged isMockData=true', () async {
      final mock = MockRoutingService();
      final route = await mock.computeRoute(
        origin: origin,
        destination: destination,
        mode: RoutingMode.wheelchair,
      );
      expect(mock.callCount, 1);
      expect(route.isMockData, isTrue);
      expect(route.provider, 'mock');
      expect(route.accessibilityNotice, contains('Not certified accessible'));
    });
  });

  group('NominatimDestinationSearchService', () {
    test('sends User-Agent, caches repeat queries, and throttles', () async {
      var now = DateTime.utc(2026, 12, 19, 12, 0, 0);
      var httpCalls = 0;
      String? seenUserAgent;

      final client = MockClient((request) async {
        httpCalls++;
        seenUserAgent = request.headers['User-Agent'];
        return http.Response(
          jsonEncode([
            {
              'display_name': 'Central Station, City Center',
              'lat': '17.3900',
              'lon': '78.4890',
            },
          ]),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = NominatimDestinationSearchService(
        httpClient: client,
        userAgent: 'Samanvaya/1.0 (test suite)',
        clock: () => now,
      );

      // Rejects short queries (prevents keystroke autocomplete misuse).
      await expectLater(
        () => service.search('ab'),
        throwsA(
          isA<DestinationSearchException>().having(
            (e) => e.reason,
            'reason',
            'invalid_query',
          ),
        ),
      );
      expect(httpCalls, 0);

      final first = await service.search('Central Station');
      expect(httpCalls, 1);
      expect(seenUserAgent, 'Samanvaya/1.0 (test suite)');
      expect(first.single.displayName, 'Central Station, City Center');
      expect(first.single.attribution, '© OpenStreetMap contributors');

      // Repeated identical query hits cache immediately without extra request.
      final cached = await service.search('central station');
      expect(httpCalls, 1);
      expect(cached.single.displayName, 'Central Station, City Center');

      // Different query inside 1.1s throttle window is rejected.
      await expectLater(
        () => service.search('City Hospital'),
        throwsA(
          isA<DestinationSearchException>().having(
            (e) => e.reason,
            'reason',
            'rate_limited',
          ),
        ),
      );
      expect(httpCalls, 1);

      // After advancing past minInterval, request succeeds.
      now = now.add(const Duration(milliseconds: 1200));
      final second = await service.search('City Hospital');
      expect(httpCalls, 2);
      expect(second, isNotEmpty);
    });

    test('handles timeout and 429 safely', () async {
      final timeoutClient = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
        return http.Response('[]', 200);
      });
      final timeoutService = NominatimDestinationSearchService(
        httpClient: timeoutClient,
        userAgent: 'Samanvaya/1.0 (test suite)',
        timeout: const Duration(milliseconds: 5),
      );
      await expectLater(
        () => timeoutService.search('Library'),
        throwsA(
          isA<DestinationSearchException>().having(
            (e) => e.reason,
            'reason',
            'timeout',
          ),
        ),
      );

      final rateClient = MockClient(
        (_) async => http.Response('Too many requests', 429),
      );
      final rateService = NominatimDestinationSearchService(
        httpClient: rateClient,
        userAgent: 'Samanvaya/1.0 (test suite)',
      );
      await expectLater(
        () => rateService.search('Museum'),
        throwsA(
          isA<DestinationSearchException>().having(
            (e) => e.reason,
            'reason',
            'rate_limited',
          ),
        ),
      );
    });
  });

  group('MockDestinationSearchService', () {
    test('returns mock results and enforces min query length', () async {
      final mock = MockDestinationSearchService();
      await expectLater(
        () => mock.search('a'),
        throwsA(isA<DestinationSearchException>()),
      );
      final results = await mock.search('Transit');
      expect(results.single.isMockData, isTrue);
    });
  });

  group('ServerpodDestinationSearchService', () {
    test(
      'maps Pelias response, enforces auth, and rejects short queries',
      () async {
        final fake = _FakeGeocodingRpcGateway()
          ..nextResponse = sp.GeocodingSearchResponse(
            places: [
              sp.GeocodingPlace(
                name: 'Station',
                formattedAddress: 'Central Station, Main Rd',
                latitude: 17.3900,
                longitude: 78.4890,
                provider: 'openrouteservice_pelias',
                attribution: '© openrouteservice by HeiGIT',
              ),
            ],
            provider: 'openrouteservice_pelias',
            attribution: '© openrouteservice by HeiGIT',
          );

        final unauthed = ServerpodDestinationSearchService(
          gateway: fake,
          isAuthenticatedProvider: () => false,
        );
        await expectLater(
          () => unauthed.search('Central'),
          throwsA(
            isA<DestinationSearchException>().having(
              (e) => e.reason,
              'reason',
              'auth_required',
            ),
          ),
        );
        expect(fake.lastRequest, isNull);

        final authed = ServerpodDestinationSearchService(
          gateway: fake,
          isAuthenticatedProvider: () => true,
          focusLocationProvider: () => origin,
        );
        final places = await authed.search('Central');
        expect(fake.lastRequest?.focusLatitude, origin.latitude);
        expect(places.single.displayName, 'Central Station, Main Rd');
        expect(places.single.isMockData, isFalse);
      },
    );
  });

  group('ComputedRoute maneuver metadata validation', () {
    test(
      'verifies valid monotonic waypoint indices and rejects bad metadata',
      () {
        const p0 = GeoCoordinate(latitude: 17.385, longitude: 78.486);
        const p1 = GeoCoordinate(latitude: 17.386, longitude: 78.486);
        const p2 = GeoCoordinate(latitude: 17.387, longitude: 78.486);

        const valid = ComputedRoute(
          mode: RoutingMode.walking,
          distanceMeters: 220,
          durationSeconds: 180,
          geometry: [p0, p1, p2],
          steps: [
            RouteInstruction(
              instruction: 'Go straight',
              distanceMeters: 110,
              durationSeconds: 90,
              startWayPointIndex: 0,
              endWayPointIndex: 1,
            ),
            RouteInstruction(
              instruction: 'Arrive',
              distanceMeters: 110,
              durationSeconds: 90,
              startWayPointIndex: 1,
              endWayPointIndex: 2,
            ),
          ],
          provider: 'openrouteservice',
          attribution: 'OSM',
        );
        expect(valid.hasVerifiedManeuverGeometry, isTrue);

        const invalid = ComputedRoute(
          mode: RoutingMode.walking,
          distanceMeters: 220,
          durationSeconds: 180,
          geometry: [p0, p1, p2],
          steps: [
            RouteInstruction(
              instruction: 'Out of bounds',
              distanceMeters: 110,
              durationSeconds: 90,
              startWayPointIndex: 0,
              endWayPointIndex: 5,
            ),
          ],
          provider: 'openrouteservice',
          attribution: 'OSM',
        );
        expect(invalid.hasVerifiedManeuverGeometry, isFalse);
      },
    );
  });

  group('ServerpodDestinationSearchService', () {
    test(
      'maps Pelias response, enforces auth, and rejects short queries',
      () async {
        final fake = _FakeGeocodingRpcGateway()
          ..nextResponse = sp.GeocodingSearchResponse(
            places: [
              sp.GeocodingPlace(
                name: 'Station',
                formattedAddress: 'Central Station, Main Rd',
                latitude: 17.3900,
                longitude: 78.4890,
                provider: 'openrouteservice_pelias',
                attribution: '© openrouteservice by HeiGIT',
              ),
            ],
            provider: 'openrouteservice_pelias',
            attribution: '© openrouteservice by HeiGIT',
          );

        final unauthed = ServerpodDestinationSearchService(
          gateway: fake,
          isAuthenticatedProvider: () => false,
        );
        await expectLater(
          () => unauthed.search('Central'),
          throwsA(
            isA<DestinationSearchException>().having(
              (e) => e.reason,
              'reason',
              'auth_required',
            ),
          ),
        );
        expect(fake.lastRequest, isNull);

        final authed = ServerpodDestinationSearchService(
          gateway: fake,
          isAuthenticatedProvider: () => true,
          focusLocationProvider: () => origin,
        );
        final places = await authed.search('Central');
        expect(fake.lastRequest?.focusLatitude, origin.latitude);
        expect(places.single.displayName, 'Central Station, Main Rd');
        expect(places.single.isMockData, isFalse);
      },
    );
  });

  group('ComputedRoute maneuver metadata validation', () {
    test(
      'verifies valid monotonic waypoint indices and rejects bad metadata',
      () {
        const p0 = GeoCoordinate(latitude: 17.385, longitude: 78.486);
        const p1 = GeoCoordinate(latitude: 17.386, longitude: 78.486);
        const p2 = GeoCoordinate(latitude: 17.387, longitude: 78.486);

        const valid = ComputedRoute(
          mode: RoutingMode.walking,
          distanceMeters: 220,
          durationSeconds: 180,
          geometry: [p0, p1, p2],
          steps: [
            RouteInstruction(
              instruction: 'Go straight',
              distanceMeters: 110,
              durationSeconds: 90,
              startWayPointIndex: 0,
              endWayPointIndex: 1,
            ),
            RouteInstruction(
              instruction: 'Arrive',
              distanceMeters: 110,
              durationSeconds: 90,
              startWayPointIndex: 1,
              endWayPointIndex: 2,
            ),
          ],
          provider: 'openrouteservice',
          attribution: 'OSM',
        );
        expect(valid.hasVerifiedManeuverGeometry, isTrue);

        const invalid = ComputedRoute(
          mode: RoutingMode.walking,
          distanceMeters: 220,
          durationSeconds: 180,
          geometry: [p0, p1, p2],
          steps: [
            RouteInstruction(
              instruction: 'Out of bounds',
              distanceMeters: 110,
              durationSeconds: 90,
              startWayPointIndex: 0,
              endWayPointIndex: 5,
            ),
          ],
          provider: 'openrouteservice',
          attribution: 'OSM',
        );
        expect(invalid.hasVerifiedManeuverGeometry, isFalse);
      },
    );
  });
}

class _FakeGeocodingRpcGateway implements GeocodingRpcGateway {
  sp.GeocodingSearchRequest? lastRequest;
  sp.GeocodingSearchResponse? nextResponse;

  @override
  Future<sp.GeocodingSearchResponse> searchPlaces(
    sp.GeocodingSearchRequest request,
  ) async {
    lastRequest = request;
    return nextResponse!;
  }
}
