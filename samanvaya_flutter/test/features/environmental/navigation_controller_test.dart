import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/destination_search_service.dart';
import 'package:samanvaya/core/services/routing_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/features/environmental/models/location_models.dart';
import 'package:samanvaya/features/environmental/models/navigation_models.dart';
import 'package:samanvaya/features/environmental/providers/navigation_controller.dart';
import 'package:samanvaya/features/environmental/services/location_service.dart';
import 'package:samanvaya/features/environmental/services/navigation_position_stream.dart';

class _FakePositionStream implements NavigationPositionStream {
  final StreamController<LocationSnapshot> controller =
      StreamController<LocationSnapshot>.broadcast();
  bool canceled = false;

  @override
  Stream<LocationSnapshot> watchPosition() => controller.stream;

  void emit(LocationSnapshot snapshot) => controller.add(snapshot);

  Future<void> dispose() => controller.close();
}

class _RecordingSpeechCoordinator implements SpeechCoordinator {
  final ValueNotifier<SpeechPlaybackState> _state =
      ValueNotifier<SpeechPlaybackState>(SpeechPlaybackState.idle);
  final List<SpeechRequest> requests = <SpeechRequest>[];
  final List<SpeechOwner> stoppedOwners = <SpeechOwner>[];

  @override
  ValueListenable<SpeechPlaybackState> get state => _state;

  @override
  Future<SpeechOutcome> speak(SpeechRequest request) async {
    requests.add(request);
    return SpeechOutcome.completed;
  }

  @override
  Future<void> stopForOwner(SpeechOwner owner) async {
    stoppedOwners.add(owner);
  }

  @override
  Future<void> stopAll() async => stopForOwner(SpeechOwner.environmental);

  @override
  Future<void> onActiveModuleChanged(SpeechOwner? activeOwner) async {}

  @override
  void dispose() => _state.dispose();
}

class _ControllableRoutingService implements RoutingService {
  ComputedRoute? nextRoute;
  Object? nextError;
  int callCount = 0;
  RoutingMode? lastMode;
  GeoCoordinate? lastOrigin;

  @override
  Future<ComputedRoute> computeRoute({
    required GeoCoordinate origin,
    required GeoCoordinate destination,
    required RoutingMode mode,
    String language = 'en',
  }) async {
    callCount++;
    lastMode = mode;
    lastOrigin = origin;
    final err = nextError;
    if (err != null) {
      throw err;
    }
    return nextRoute!;
  }
}

void main() {
  const start = GeoCoordinate(latitude: 17.3850, longitude: 78.4867);
  const mid = GeoCoordinate(latitude: 17.3870, longitude: 78.4867);
  const end = GeoCoordinate(latitude: 17.3890, longitude: 78.4867);

  ComputedRoute buildSampleRoute({
    RoutingMode mode = RoutingMode.walking,
  }) => ComputedRoute(
    mode: mode,
    distanceMeters: 445,
    durationSeconds: mode == RoutingMode.wheelchair ? 420 : 340,
    geometry: const <GeoCoordinate>[start, mid, end],
    steps: const <RouteInstruction>[
      RouteInstruction(
        instruction: 'Continue straight north for 220 meters.',
        distanceMeters: 220,
        durationSeconds: 170,
        maneuverType: 11,
      ),
      RouteInstruction(
        instruction: 'Arrive at Central Station.',
        distanceMeters: 225,
        durationSeconds: 170,
        maneuverType: 10,
      ),
    ],
    provider: 'openrouteservice',
    attribution:
        '© openrouteservice by HeiGIT | Data from OpenStreetMap contributors',
    accessibilityNotice: mode == RoutingMode.wheelchair
        ? 'Not certified accessible or guaranteed obstacle-free.'
        : null,
  );

  group('NavigationController search & routing', () {
    test('supports search selection, current location, and swap', () async {
      final controller = NavigationController(
        locationService: MockLocationService(),
        destinationSearchService: MockDestinationSearchService(
          results: const <DestinationResult>[
            DestinationResult(
              displayName: 'Central Station',
              coordinate: end,
              provider: 'mock',
              attribution: 'Mock fixture',
              isMockData: true,
            ),
          ],
        ),
        routingService: MockRoutingService(),
      );
      addTearDown(controller.dispose);

      final usedGps = await controller.useCurrentLocationAsSource();
      expect(usedGps, isTrue);
      expect(controller.state.source?.isCurrentLocation, isTrue);

      await controller.searchPlaces(
        target: NavigationSearchTarget.destination,
        query: 'Central Station',
      );
      expect(
        controller.state.searchResults.single.displayName,
        'Central Station',
      );

      controller.selectSearchResult(
        NavigationSearchTarget.destination,
        controller.state.searchResults.single,
      );
      expect(controller.state.destination?.label, 'Central Station');
      expect(controller.state.canCalculateRoute, isTrue);

      controller.swapLocations();
      expect(controller.state.source?.label, 'Central Station');
      expect(controller.state.destination?.isCurrentLocation, isTrue);
    });

    test(
      'surfaces honest unconfigured state without fabricating results',
      () async {
        final controller = NavigationController(
          locationService: MockLocationService(),
          destinationSearchService:
              const UnconfiguredDestinationSearchService(),
          routingService: _ControllableRoutingService()
            ..nextError = const RoutingUnavailableError(
              reason: 'auth_required',
              message: 'Sign in to calculate live routes.',
            ),
        );
        addTearDown(controller.dispose);

        await controller.searchPlaces(
          target: NavigationSearchTarget.destination,
          query: 'Library',
        );
        expect(controller.state.searchResults, isEmpty);
        expect(
          controller.state.searchUnavailableMessage,
          contains('public Nominatim'),
        );

        await controller.useCurrentLocationAsSource();
        controller.selectSearchResult(
          NavigationSearchTarget.destination,
          const DestinationResult(
            displayName: 'Library',
            coordinate: end,
            provider: 'test',
            attribution: 'test',
          ),
        );

        final ok = await controller.calculateRoute();
        expect(ok, isFalse);
        expect(controller.state.route, isNull);
        expect(controller.state.phase, NavigationPhase.error);
        expect(controller.state.errorMessage, contains('Sign in'));
      },
    );

    test('calculates walking and wheelchair routes with notice', () async {
      final routing = _ControllableRoutingService()
        ..nextRoute = buildSampleRoute(mode: RoutingMode.wheelchair);
      final controller = NavigationController(
        locationService: MockLocationService(),
        destinationSearchService: MockDestinationSearchService(),
        routingService: routing,
      );
      addTearDown(controller.dispose);

      controller.setMode(RoutingMode.wheelchair);
      await controller.useCurrentLocationAsSource();
      controller.selectSearchResult(
        NavigationSearchTarget.destination,
        const DestinationResult(
          displayName: 'Central Station',
          coordinate: end,
          provider: 'test',
          attribution: 'test',
        ),
      );

      final ok = await controller.calculateRoute();
      expect(ok, isTrue);
      expect(routing.lastMode, RoutingMode.wheelchair);
      expect(controller.state.phase, NavigationPhase.routeReady);
      expect(
        controller.state.route?.accessibilityNotice,
        contains('Not certified accessible'),
      );
      expect(controller.state.hasVerifiedManeuverGeometry, isFalse);
    });
  });

  group('NavigationController real-time guidance', () {
    test(
      'handles start, pause, resume, repeat, mute, stop, and cleanup',
      () async {
        final stream = _FakePositionStream();
        final speech = _RecordingSpeechCoordinator();
        final routing = _ControllableRoutingService()
          ..nextRoute = buildSampleRoute();
        var now = DateTime.utc(2026, 12, 19, 12, 0, 0);

        final controller = NavigationController(
          locationService: MockLocationService(),
          destinationSearchService: MockDestinationSearchService(),
          routingService: routing,
          positionStream: stream,
          speechCoordinator: speech,
          clock: () => now,
        );
        addTearDown(stream.dispose);
        addTearDown(speech.dispose);

        await controller.useCurrentLocationAsSource();
        controller.selectSearchResult(
          NavigationSearchTarget.destination,
          const DestinationResult(
            displayName: 'Central Station',
            coordinate: end,
            provider: 'test',
            attribution: 'test',
          ),
        );
        await controller.calculateRoute();

        await controller.startNavigation();
        expect(controller.state.phase, NavigationPhase.navigating);
        expect(speech.requests.length, 1);
        expect(speech.requests.last.owner, SpeechOwner.environmental);
        expect(speech.requests.last.priority, SpeechPriority.automatic);

        // Pause & resume
        await controller.pauseNavigation();
        expect(controller.state.phase, NavigationPhase.paused);
        expect(speech.stoppedOwners, contains(SpeechOwner.environmental));

        await controller.resumeNavigation();
        expect(controller.state.phase, NavigationPhase.navigating);

        // Mute suppresses automatic announcements but Repeat still speaks explicitly
        controller.toggleMute();
        expect(controller.state.isMuted, isTrue);
        await controller.repeatCurrentInstruction();
        expect(speech.requests.last.priority, SpeechPriority.explicit);
        expect(speech.requests.last.text, contains('Continue straight'));

        // Stop cleans up environmental speech only
        await controller.stopNavigation();
        expect(controller.state.phase, NavigationPhase.routeReady);

        controller.dispose();
      },
    );

    test(
      'pauses guidance on poor GPS accuracy or stale fix and prevents duplicate speech',
      () async {
        final stream = _FakePositionStream();
        final speech = _RecordingSpeechCoordinator();
        final routing = _ControllableRoutingService()
          ..nextRoute = buildSampleRoute();
        final now = DateTime.utc(2026, 12, 19, 12, 0, 0);

        final controller = NavigationController(
          locationService: MockLocationService(),
          destinationSearchService: MockDestinationSearchService(),
          routingService: routing,
          positionStream: stream,
          speechCoordinator: speech,
          clock: () => now,
        );
        addTearDown(controller.dispose);
        addTearDown(stream.dispose);
        addTearDown(speech.dispose);

        await controller.useCurrentLocationAsSource();
        controller.selectSearchResult(
          NavigationSearchTarget.destination,
          const DestinationResult(
            displayName: 'Central Station',
            coordinate: end,
            provider: 'test',
            attribution: 'test',
          ),
        );
        await controller.calculateRoute();
        await controller.startNavigation();

        final initialCount = speech.requests.length;

        // Low accuracy (120m > 30m threshold)
        await controller.handlePositionUpdate(
          LocationSnapshot(
            latitude: start.latitude,
            longitude: start.longitude,
            accuracyMeters: 120,
            capturedAt: now,
          ),
        );
        expect(controller.state.phase, NavigationPhase.gpsSignalUnavailable);
        expect(speech.requests.length, initialCount + 1);

        // Second bad fix should NOT duplicate the paused announcement.
        await controller.handlePositionUpdate(
          LocationSnapshot(
            latitude: start.latitude,
            longitude: start.longitude,
            accuracyMeters: 140,
            capturedAt: now,
          ),
        );
        expect(speech.requests.length, initialCount + 1);

        // Reliable fix resumes navigating and updates remaining distance.
        await controller.handlePositionUpdate(
          LocationSnapshot(
            latitude: mid.latitude,
            longitude: mid.longitude,
            accuracyMeters: 10,
            capturedAt: now,
          ),
        );
        expect(controller.state.phase, NavigationPhase.navigating);
        expect(controller.state.remainingDistanceMeters, lessThan(260));
      },
    );

    test(
      'distinguishes single GPS drift from sustained off-route and enforces reroute cooldown',
      () async {
        final stream = _FakePositionStream();
        final speech = _RecordingSpeechCoordinator();
        final routing = _ControllableRoutingService()
          ..nextRoute = buildSampleRoute();
        var now = DateTime.utc(2026, 12, 19, 12, 0, 0);

        final controller = NavigationController(
          locationService: MockLocationService(),
          destinationSearchService: MockDestinationSearchService(),
          routingService: routing,
          positionStream: stream,
          speechCoordinator: speech,
          clock: () => now,
        );
        addTearDown(controller.dispose);
        addTearDown(stream.dispose);
        addTearDown(speech.dispose);

        await controller.useCurrentLocationAsSource();
        controller.selectSearchResult(
          NavigationSearchTarget.destination,
          const DestinationResult(
            displayName: 'Central Station',
            coordinate: end,
            provider: 'test',
            attribution: 'test',
          ),
        );
        await controller.calculateRoute();
        expect(routing.callCount, 1);
        await controller.startNavigation();

        // ~100m east of route.
        final offRoutePos = LocationSnapshot(
          latitude: mid.latitude,
          longitude: mid.longitude + 0.001,
          accuracyMeters: 8,
          capturedAt: now,
        );

        // Two fixes are tolerated as possible GPS drift.
        await controller.handlePositionUpdate(offRoutePos);
        await controller.handlePositionUpdate(offRoutePos);
        expect(controller.state.phase, NavigationPhase.navigating);
        expect(routing.callCount, 1);

        // Third sustained fix triggers off-route + reroute from current location.
        await controller.handlePositionUpdate(offRoutePos);
        expect(routing.callCount, 2);
        expect(
          routing.lastOrigin?.longitude,
          closeTo(offRoutePos.longitude, 0.0001),
        );

        // Within 30s cooldown, three more off-route fixes do NOT reroute again.
        now = now.add(const Duration(seconds: 5));
        final off2 = LocationSnapshot(
          latitude: mid.latitude,
          longitude: mid.longitude + 0.001,
          accuracyMeters: 8,
          capturedAt: now,
        );
        await controller.handlePositionUpdate(off2);
        await controller.handlePositionUpdate(off2);
        await controller.handlePositionUpdate(off2);
        expect(controller.state.phase, NavigationPhase.offRoute);
        expect(routing.callCount, 2);
      },
    );

    test(
      'detects arrival only when reliable location reaches destination',
      () async {
        final stream = _FakePositionStream();
        final speech = _RecordingSpeechCoordinator();
        final routing = _ControllableRoutingService()
          ..nextRoute = buildSampleRoute();
        final now = DateTime.utc(2026, 12, 19, 12, 0, 0);

        final controller = NavigationController(
          locationService: MockLocationService(),
          destinationSearchService: MockDestinationSearchService(),
          routingService: routing,
          positionStream: stream,
          speechCoordinator: speech,
          clock: () => now,
        );
        addTearDown(controller.dispose);
        addTearDown(stream.dispose);
        addTearDown(speech.dispose);

        await controller.useCurrentLocationAsSource();
        controller.selectSearchResult(
          NavigationSearchTarget.destination,
          const DestinationResult(
            displayName: 'Central Station',
            coordinate: end,
            provider: 'test',
            attribution: 'test',
          ),
        );
        await controller.calculateRoute();
        await controller.startNavigation();

        await controller.handlePositionUpdate(
          LocationSnapshot(
            latitude: end.latitude,
            longitude: end.longitude,
            accuracyMeters: 8,
            capturedAt: now,
          ),
        );
        expect(controller.state.phase, NavigationPhase.arrived);
        expect(controller.state.remainingDistanceMeters, 0);
        expect(speech.requests.last.text, 'You have reached your destination.');
      },
    );

    test(
      'fires advance and immediate geometry-indexed turn announcements once and prevents false loop arrival',
      () async {
        // 4-point route: p0 -> p1 (~111m N) -> p2 (~222m N, turn) -> p3 (~267m N)
        const p0 = GeoCoordinate(latitude: 17.3850, longitude: 78.4867);
        const p1 = GeoCoordinate(latitude: 17.3860, longitude: 78.4867);
        const p2 = GeoCoordinate(latitude: 17.3870, longitude: 78.4867);
        const p3 = GeoCoordinate(latitude: 17.3874, longitude: 78.4867);

        const indexedRoute = ComputedRoute(
          mode: RoutingMode.walking,
          distanceMeters: 267,
          durationSeconds: 210,
          geometry: <GeoCoordinate>[p0, p1, p2, p3],
          steps: <RouteInstruction>[
            RouteInstruction(
              instruction: 'Walk north on Main Street.',
              distanceMeters: 222,
              durationSeconds: 175,
              maneuverType: 11,
              startWayPointIndex: 0,
              endWayPointIndex: 2,
              streetName: 'Main Street',
            ),
            RouteInstruction(
              instruction: 'Turn right at the corner.',
              distanceMeters: 45,
              durationSeconds: 35,
              maneuverType: 1,
              startWayPointIndex: 2,
              endWayPointIndex: 3,
            ),
          ],
          provider: 'openrouteservice',
          attribution: '© openrouteservice',
        );

        final stream = _FakePositionStream();
        final speech = _RecordingSpeechCoordinator();
        final routing = _ControllableRoutingService()..nextRoute = indexedRoute;
        final now = DateTime.utc(2026, 12, 19, 12, 0, 0);

        final controller = NavigationController(
          locationService: MockLocationService(),
          destinationSearchService: MockDestinationSearchService(),
          routingService: routing,
          positionStream: stream,
          speechCoordinator: speech,
          clock: () => now,
        );
        addTearDown(controller.dispose);
        addTearDown(stream.dispose);
        addTearDown(speech.dispose);

        await controller.useCurrentLocationAsSource();
        controller.selectSearchResult(
          NavigationSearchTarget.destination,
          const DestinationResult(
            displayName: 'Corner',
            coordinate: p3,
            provider: 'test',
            attribution: 'test',
          ),
        );
        await controller.calculateRoute();
        expect(controller.state.hasVerifiedManeuverGeometry, isTrue);

        await controller.startNavigation();
        expect(speech.requests.length, 1);

        // ~78m before p2 (inside 100m advance window, outside 25m immediate)
        await controller.handlePositionUpdate(
          LocationSnapshot(
            latitude: 17.3863,
            longitude: 78.4867,
            accuracyMeters: 5,
            capturedAt: now,
          ),
        );
        expect(speech.requests.length, 2);
        expect(speech.requests.last.text, startsWith('In '));
        expect(
          speech.requests.last.text,
          contains('Turn right at the corner.'),
        );

        // Repeated noisy fix in advance window does NOT duplicate speech.
        await controller.handlePositionUpdate(
          LocationSnapshot(
            latitude: 17.38635,
            longitude: 78.4867,
            accuracyMeters: 5,
            capturedAt: now,
          ),
        );
        expect(speech.requests.length, 2);

        // ~11m before p2 (inside 25m immediate window) -> announces once & advances step.
        await controller.handlePositionUpdate(
          LocationSnapshot(
            latitude: 17.3869,
            longitude: 78.4867,
            accuracyMeters: 5,
            capturedAt: now,
          ),
        );
        expect(speech.requests.length, 3);
        expect(speech.requests.last.text, 'Turn right at the corner.');
        expect(controller.state.currentStepIndex, 1);

        // Loop route test: passing near destination while on step 0 does NOT trigger false arrival.
        final loopController = NavigationController(
          locationService: MockLocationService(),
          destinationSearchService: MockDestinationSearchService(),
          routingService: _ControllableRoutingService()
            ..nextRoute = const ComputedRoute(
              mode: RoutingMode.walking,
              distanceMeters: 400,
              durationSeconds: 300,
              geometry: <GeoCoordinate>[p0, p1, p2, p0],
              steps: <RouteInstruction>[
                RouteInstruction(
                  instruction: 'Out',
                  distanceMeters: 200,
                  durationSeconds: 150,
                  startWayPointIndex: 0,
                  endWayPointIndex: 2,
                ),
                RouteInstruction(
                  instruction: 'Return',
                  distanceMeters: 200,
                  durationSeconds: 150,
                  startWayPointIndex: 2,
                  endWayPointIndex: 3,
                ),
              ],
              provider: 'openrouteservice',
              attribution: '© openrouteservice',
            ),
          positionStream: stream,
          speechCoordinator: speech,
          clock: () => now,
        );
        addTearDown(loopController.dispose);
        await loopController.useCurrentLocationAsSource();
        loopController.selectSearchResult(
          NavigationSearchTarget.destination,
          const DestinationResult(
            displayName: 'Loop end',
            coordinate: p0,
            provider: 'test',
            attribution: 'test',
          ),
        );
        await loopController.calculateRoute();
        await loopController.startNavigation();
        await loopController.handlePositionUpdate(
          LocationSnapshot(
            latitude: p0.latitude,
            longitude: p0.longitude,
            accuracyMeters: 5,
            capturedAt: now,
          ),
        );
        expect(loopController.state.phase, NavigationPhase.navigating);
      },
    );
  });
}
