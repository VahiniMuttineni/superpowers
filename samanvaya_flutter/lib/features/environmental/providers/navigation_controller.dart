import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/services/destination_search_service.dart';
import '../../../core/services/routing_service.dart';
import '../../../core/services/speech_coordinator.dart';
import '../models/location_models.dart';
import '../models/navigation_models.dart';
import '../services/location_service.dart';
import '../services/navigation_position_stream.dart';

/// Feature-owned controller managing Phase B2 search, Phase B3 route
/// calculation, and Phase B4 foreground assistive navigation lifecycle.
///
/// Safety & privacy invariants:
/// - Never logs raw GPS coordinates, destination queries, or route geometry.
/// - Never persists location history or search queries.
/// - Never fabricates straight-line routes when a routing provider fails.
/// - Never fabricates maneuver coordinates or turn distances when `RouteStep`
///   lacks verified geometry waypoint indices (`hasVerifiedManeuverGeometry`).
/// - Uses only the shared [SpeechCoordinator] with [SpeechOwner.environmental].
class NavigationController extends ChangeNotifier {
  NavigationController({
    required this._locationService,
    required this._destinationSearchService,
    required this._routingService,
    this._positionStream,
    this._speechCoordinator,
    DateTime Function()? clock,
    this.maxAcceptableAccuracyMeters = 30.0,
    this.maxFixAge = const Duration(seconds: 15),
    this.offRouteThresholdMeters = 35.0,
    this.offRouteSustainedFixes = 3,
    this.rerouteCooldown = const Duration(seconds: 30),
    this.arrivalThresholdMeters = 20.0,
    this.advanceAnnouncementDistanceMeters = 100.0,
    this.immediateAnnouncementDistanceMeters = 25.0,
    bool audioAlertsEnabled = true,
    bool initialMuted = false,
  }) : _clock = clock ?? (() => DateTime.now().toUtc()),
       _state = NavigationState(
         audioAlertsEnabled: audioAlertsEnabled,
         isMuted: initialMuted,
       );

  final LocationService _locationService;
  final DestinationSearchService _destinationSearchService;
  final RoutingService _routingService;
  final NavigationPositionStream? _positionStream;
  final SpeechCoordinator? _speechCoordinator;
  final DateTime Function() _clock;

  final double maxAcceptableAccuracyMeters;
  final Duration maxFixAge;
  final double offRouteThresholdMeters;
  final int offRouteSustainedFixes;
  final Duration rerouteCooldown;
  final double arrivalThresholdMeters;
  final double advanceAnnouncementDistanceMeters;
  final double immediateAnnouncementDistanceMeters;

  NavigationState _state;
  StreamSubscription<LocationSnapshot>? _positionSubscription;
  int _consecutiveOffRouteFixes = 0;
  int _currentSegmentIndex = 0;
  final Set<String> _spokenStepAnnouncements = <String>{};
  DateTime? _lastRerouteAt;
  String? _lastAutoAnnouncementKey;
  int _routeRequestEpoch = 0;
  int _searchRequestEpoch = 0;
  bool _disposed = false;

  /// Non-certification safety disclaimer required in the navigation UI.
  static const String assistiveDisclaimer =
      'SAMANVAYA provides assistive navigation guidance only and is not a '
      'replacement for mobility aids, guide dogs, or professional assistance.';

  /// Honest note explaining the missing backend contract for step-by-step
  /// geometry-indexed maneuver triggers.
  static const String missingManeuverMetadataNotice =
      'Live turn-by-turn maneuver distance tracking is awaiting Member 1\'s '
      'shared RouteStep waypoint-index contract (way_points). You can still '
      'track off-route drift, remaining route distance, arrival, and read '
      'ordered provider instructions explicitly.';

  NavigationState get state => _state;

  /// Attribution text exposed by the active [DestinationSearchService].
  String get searchAttribution => _destinationSearchService.attribution;

  /// True when the active search service is a mock fixture provider.
  bool get isMockSearchProvider =>
      _destinationSearchService is MockDestinationSearchService;

  /// True when the active routing service is a mock fixture provider.
  bool get isMockRoutingProvider => _routingService is MockRoutingService;

  /// Updates the user's shared `audioAlertsEnabled` preference flag.
  void updateAudioAlertsEnabled(bool enabled) {
    if (_state.audioAlertsEnabled == enabled) {
      return;
    }
    _emit(_state.copyWith(audioAlertsEnabled: enabled));
  }

  /// Updates pedestrian routing mode (`walking` or `wheelchair`).
  void setMode(RoutingMode mode) {
    if (_state.mode == mode) {
      return;
    }
    _emit(_state.copyWith(mode: mode));
  }

  /// Sets the route origin directly from the current foreground GPS fix.
  Future<bool> useCurrentLocationAsSource({
    LocationSnapshot? knownLocation,
  }) async {
    LocationSnapshot? snapshot = knownLocation;
    if (snapshot == null) {
      try {
        final permission = await _locationService.checkPermission();
        if (permission != LocationPermissionState.granted) {
          _emit(
            _state.copyWith(
              searchErrorMessage:
                  'Grant foreground location permission to use your current position.',
            ),
          );
          return false;
        }
        snapshot = await _locationService.getCurrentLocation();
      } catch (_) {
        _emit(
          _state.copyWith(
            searchErrorMessage:
                'Could not read your current location. Try again or search manually.',
          ),
        );
        return false;
      }
    }

    if (_disposed) {
      return false;
    }
    if (snapshot == null || !snapshot.hasValidCoordinates) {
      _emit(
        _state.copyWith(
          searchErrorMessage: 'Current GPS position is not available yet.',
        ),
      );
      return false;
    }

    _emit(
      _state.copyWith(
        source: SelectedPlace(
          label: 'Current location',
          coordinate: GeoCoordinate(
            latitude: snapshot.latitude,
            longitude: snapshot.longitude,
          ),
          isCurrentLocation: true,
        ),
        clearSearchError: true,
        clearSearchUnavailable: true,
        searchResults: const <DestinationResult>[],
        searchHasRun: false,
        clearActiveSearchTarget: true,
        clearErrorMessage: true,
      ),
    );
    return true;
  }

  /// Runs an explicit (submit-only) destination search for [target].
  Future<void> searchPlaces({
    required NavigationSearchTarget target,
    required String query,
  }) async {
    final epoch = ++_searchRequestEpoch;
    _emit(
      _state.copyWith(
        activeSearchTarget: target,
        isSearching: true,
        searchResults: const <DestinationResult>[],
        searchHasRun: false,
        clearSearchError: true,
        clearSearchUnavailable: true,
      ),
    );

    try {
      final results = await _destinationSearchService.search(query);
      if (_disposed || epoch != _searchRequestEpoch) {
        return;
      }
      _emit(
        _state.copyWith(
          activeSearchTarget: target,
          isSearching: false,
          searchResults: results,
          searchHasRun: true,
          clearSearchError: true,
          clearSearchUnavailable: true,
        ),
      );
    } on DestinationSearchException catch (error) {
      if (_disposed || epoch != _searchRequestEpoch) {
        return;
      }
      final isUnavailable = error.reason == 'unconfigured';
      _emit(
        _state.copyWith(
          activeSearchTarget: target,
          isSearching: false,
          searchResults: const <DestinationResult>[],
          searchHasRun: true,
          searchErrorMessage: isUnavailable ? null : error.message,
          searchUnavailableMessage: isUnavailable ? error.message : null,
        ),
      );
    } catch (_) {
      if (_disposed || epoch != _searchRequestEpoch) {
        return;
      }
      _emit(
        _state.copyWith(
          activeSearchTarget: target,
          isSearching: false,
          searchResults: const <DestinationResult>[],
          searchHasRun: true,
          searchErrorMessage:
              'Could not complete destination search. Please retry.',
        ),
      );
    }
  }

  /// Selects a geocoding [result] as the source or destination.
  void selectSearchResult(
    NavigationSearchTarget target,
    DestinationResult result,
  ) {
    final place = SelectedPlace(
      label: result.displayName,
      coordinate: result.coordinate,
      isMockData: result.isMockData,
      attribution: result.attribution,
    );
    _emit(
      _state.copyWith(
        source: target == NavigationSearchTarget.source ? place : null,
        destination: target == NavigationSearchTarget.destination
            ? place
            : null,
        searchResults: const <DestinationResult>[],
        searchHasRun: false,
        clearActiveSearchTarget: true,
        clearSearchError: true,
        clearSearchUnavailable: true,
        clearErrorMessage: true,
      ),
    );
  }

  /// Clears search results and messages without changing selected endpoints.
  void clearSearchResults() {
    _searchRequestEpoch++;
    _emit(
      _state.copyWith(
        isSearching: false,
        searchResults: const <DestinationResult>[],
        searchHasRun: false,
        clearActiveSearchTarget: true,
        clearSearchError: true,
        clearSearchUnavailable: true,
      ),
    );
  }

  /// Clears the selected source or destination and resets any active route.
  void clearPlace(NavigationSearchTarget target) {
    _stopPositionStream();
    _emit(
      _state.copyWith(
        phase: NavigationPhase.idle,
        clearSource: target == NavigationSearchTarget.source,
        clearDestination: target == NavigationSearchTarget.destination,
        clearRoute: true,
        currentStepIndex: 0,
        clearRemainingDistance: true,
        clearDistanceToDestination: true,
        clearOffRouteDistance: true,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );
  }

  /// Swaps the selected source and destination places.
  void swapLocations() {
    final prevSource = _state.source;
    final prevDestination = _state.destination;
    if (prevSource == null && prevDestination == null) {
      return;
    }
    _stopPositionStream();
    _emit(
      _state.copyWith(
        phase: NavigationPhase.idle,
        source: prevDestination,
        clearSource: prevDestination == null,
        destination: prevSource,
        clearDestination: prevSource == null,
        clearRoute: true,
        currentStepIndex: 0,
        clearRemainingDistance: true,
        clearDistanceToDestination: true,
        clearOffRouteDistance: true,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );
  }

  /// Calculates a route using the configured [RoutingService].
  ///
  /// Never draws a fabricated straight-line fallback when calculation fails.
  Future<bool> calculateRoute({bool isReroute = false}) async {
    final origin = _state.source?.coordinate;
    final destination = _state.destination?.coordinate;
    if (origin == null || destination == null) {
      _emit(
        _state.copyWith(
          phase: NavigationPhase.error,
          errorMessage: 'Select both a source and destination first.',
        ),
      );
      return false;
    }

    final epoch = ++_routeRequestEpoch;
    _emit(
      _state.copyWith(
        phase: isReroute
            ? NavigationPhase.rerouting
            : NavigationPhase.calculatingRoute,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );

    try {
      final route = await _routingService.computeRoute(
        origin: origin,
        destination: destination,
        mode: _state.mode,
      );
      if (_disposed || epoch != _routeRequestEpoch) {
        return false;
      }
      _consecutiveOffRouteFixes = 0;
      _currentSegmentIndex = 0;
      _spokenStepAnnouncements.clear();
      _emit(
        _state.copyWith(
          phase: isReroute
              ? NavigationPhase.navigating
              : NavigationPhase.routeReady,
          route: route,
          currentStepIndex: 0,
          remainingDistanceMeters: route.distanceMeters,
          clearDistanceToNextManeuver: true,
          clearOffRouteDistance: true,
          clearErrorMessage: true,
          statusNotice: route.hasVerifiedManeuverGeometry
              ? null
              : route.hasStepsWithoutMetadataNotice,
          clearStatusNotice: route.hasVerifiedManeuverGeometry,
        ),
      );
      if (isReroute) {
        await _announceAuto(
          key: 'reroute_${_lastRerouteAt?.millisecondsSinceEpoch ?? 0}',
          text:
              'Route updated. Remaining distance '
              '${formatNavigationDistance(route.distanceMeters)}.',
        );
      }
      return true;
    } on RoutingValidationError catch (e) {
      if (_disposed || epoch != _routeRequestEpoch) return false;
      _emit(
        _state.copyWith(
          phase: NavigationPhase.error,
          clearRoute: !isReroute,
          errorMessage: e.message,
        ),
      );
      return false;
    } on RoutingRateLimitError catch (e) {
      if (_disposed || epoch != _routeRequestEpoch) return false;
      _emit(
        _state.copyWith(
          phase: isReroute ? NavigationPhase.offRoute : NavigationPhase.error,
          clearRoute: !isReroute,
          errorMessage: '${e.message} Retry in ${e.retryAfterSeconds}s.',
        ),
      );
      return false;
    } on RoutingUnavailableError catch (e) {
      if (_disposed || epoch != _routeRequestEpoch) return false;
      _emit(
        _state.copyWith(
          phase: isReroute ? NavigationPhase.offRoute : NavigationPhase.error,
          clearRoute: !isReroute,
          errorMessage: e.message,
        ),
      );
      return false;
    } catch (_) {
      if (_disposed || epoch != _routeRequestEpoch) return false;
      _emit(
        _state.copyWith(
          phase: isReroute ? NavigationPhase.offRoute : NavigationPhase.error,
          clearRoute: !isReroute,
          errorMessage: 'Could not calculate route. Please retry.',
        ),
      );
      return false;
    }
  }

  /// Refreshes the currently selected route from the provider.
  Future<bool> refreshRoute() => calculateRoute(isReroute: false);

  /// Clears the computed route and stops active navigation.
  Future<void> clearRoute() async {
    _routeRequestEpoch++;
    await _stopSpeech();
    _stopPositionStream();
    _consecutiveOffRouteFixes = 0;
    _lastAutoAnnouncementKey = null;
    _emit(
      _state.copyWith(
        phase: NavigationPhase.idle,
        clearRoute: true,
        currentStepIndex: 0,
        clearRemainingDistance: true,
        clearDistanceToDestination: true,
        clearOffRouteDistance: true,
        clearErrorMessage: true,
        clearStatusNotice: true,
      ),
    );
  }

  /// Begins foreground navigation on the currently ready route.
  Future<void> startNavigation() async {
    final activeRoute = _state.route;
    if (activeRoute == null) {
      return;
    }
    _consecutiveOffRouteFixes = 0;
    _currentSegmentIndex = 0;
    _spokenStepAnnouncements.clear();
    _lastAutoAnnouncementKey = null;

    _emit(
      _state.copyWith(
        phase: NavigationPhase.navigating,
        currentStepIndex: 0,
        remainingDistanceMeters: activeRoute.distanceMeters,
        clearDistanceToNextManeuver: true,
        clearOffRouteDistance: true,
        clearErrorMessage: true,
        statusNotice: activeRoute.hasVerifiedManeuverGeometry
            ? null
            : missingManeuverMetadataNotice,
        clearStatusNotice: activeRoute.hasVerifiedManeuverGeometry,
      ),
    );

    _startPositionStream();

    final firstStep = activeRoute.steps.isNotEmpty
        ? activeRoute.steps.first.instruction
        : '';
    await _announceAuto(
      key: 'nav_started',
      text: firstStep.isNotEmpty
          ? 'Navigation started. $firstStep'
          : 'Navigation started.',
    );
  }

  /// Pauses automatic navigation announcements and GPS tracking.
  Future<void> pauseNavigation() async {
    if (!_state.isActiveSession) {
      return;
    }
    _stopPositionStream();
    await _stopSpeech();
    _emit(_state.copyWith(phase: NavigationPhase.paused));
  }

  /// Resumes foreground GPS tracking and navigation announcements.
  Future<void> resumeNavigation() async {
    if (_state.phase != NavigationPhase.paused &&
        _state.phase != NavigationPhase.gpsSignalUnavailable) {
      return;
    }
    _emit(_state.copyWith(phase: NavigationPhase.navigating));
    _startPositionStream();
    await _announceAuto(
      key: 'nav_resumed_${_clock().millisecondsSinceEpoch ~/ 2000}',
      text: 'Navigation resumed.',
    );
  }

  /// Toggles mute for automatic announcements without blocking explicit Repeat.
  void toggleMute() {
    final nextMuted = !_state.isMuted;
    if (nextMuted) {
      unawaited(_stopSpeech());
    }
    _emit(_state.copyWith(isMuted: nextMuted));
  }

  /// Explicitly speaks the current provider instruction via [SpeechCoordinator].
  Future<void> repeatCurrentInstruction() async {
    final coordinator = _speechCoordinator;
    if (coordinator == null) {
      return;
    }
    final step = _state.currentInstruction;
    final text = step != null
        ? step.instruction
        : _state.route != null
        ? 'Remaining distance '
              '${formatNavigationDistance(_state.remainingDistanceMeters ?? _state.route!.distanceMeters)}.'
        : 'No active navigation instruction.';

    _emit(_state.copyWith(lastSpokenGuidance: text));
    await coordinator.speak(
      SpeechRequest(
        owner: SpeechOwner.environmental,
        priority: SpeechPriority.explicit,
        interrupt: true,
        text: text,
      ),
    );
  }

  /// Stops navigation, cancels GPS subscription, and stops environmental speech.
  Future<void> stopNavigation() async {
    _stopPositionStream();
    await _stopSpeech();
    _consecutiveOffRouteFixes = 0;
    _lastAutoAnnouncementKey = null;
    _emit(
      _state.copyWith(
        phase: _state.route != null
            ? NavigationPhase.routeReady
            : NavigationPhase.idle,
        clearOffRouteDistance: true,
        clearStatusNotice: true,
      ),
    );
  }

  /// Handles an incoming foreground GPS reading during active navigation.
  ///
  /// Public for deterministic unit tests simulating GPS position streams.
  @visibleForTesting
  Future<void> handlePositionUpdate(LocationSnapshot snapshot) async {
    if (_disposed || !_state.isActiveSession) {
      return;
    }
    final route = _state.route;
    if (route == null || route.geometry.isEmpty) {
      return;
    }

    if (!snapshot.hasValidCoordinates) {
      await _enterGpsUnavailable();
      return;
    }

    final age = _clock().difference(snapshot.capturedAt.toUtc());
    final accuracy = snapshot.accuracyMeters;
    final isStale = age > maxFixAge;
    final isInaccurate =
        accuracy == null ||
        !accuracy.isFinite ||
        accuracy > maxAcceptableAccuracyMeters;

    if (isStale || isInaccurate) {
      await _enterGpsUnavailable();
      return;
    }

    final current = GeoCoordinate(
      latitude: snapshot.latitude,
      longitude: snapshot.longitude,
    );
    final hasMetadata = route.hasVerifiedManeuverGeometry;
    final lastSegmentIndex = math.max(0, route.geometry.length - 2);

    // Project onto a forward-biased segment window when navigating to prevent
    // erroneous jumps across overlapping segments, intersections, or loops.
    final windowStart = math.max(0, _currentSegmentIndex - 1);
    final windowEnd = hasMetadata
        ? _forwardWindowEnd(route, _state.currentStepIndex, lastSegmentIndex)
        : math.min(lastSegmentIndex, _currentSegmentIndex + 6);
    final forwardMatch = _nearestPointOnPolyline(
      current,
      route.geometry,
      startSegment: windowStart,
      endSegment: windowEnd,
    );
    // Use the global match only to verify true off-route vs loop progress.
    final crossTrack = forwardMatch.distanceMeters <= offRouteThresholdMeters
        ? forwardMatch
        : _nearestPointOnPolyline(current, route.geometry);

    final destination = route.geometry.last;
    final distanceToDest = _haversineMeters(current, destination);
    final nearRouteEnd = hasMetadata
        ? _state.currentStepIndex >= route.steps.length - 1 ||
              forwardMatch.segmentIndex >= lastSegmentIndex
        : forwardMatch.segmentIndex >= lastSegmentIndex;

    // Require BOTH reliable proximity AND forward progress near the route end
    // so passing near the destination on a loop never triggers false arrival.
    if (nearRouteEnd &&
        distanceToDest <= arrivalThresholdMeters &&
        forwardMatch.distanceMeters <=
            maxAcceptableAccuracyMeters + arrivalThresholdMeters) {
      _stopPositionStream();
      _emit(
        _state.copyWith(
          phase: NavigationPhase.arrived,
          liveLocation: snapshot,
          remainingDistanceMeters: 0,
          distanceToNextManeuverMeters: 0,
          distanceToDestinationMeters: distanceToDest,
          clearOffRouteDistance: true,
          statusNotice: 'You have reached your destination.',
        ),
      );
      await _announceAuto(
        key: 'arrived',
        text: 'You have reached your destination.',
      );
      return;
    }

    if (crossTrack.distanceMeters > offRouteThresholdMeters) {
      _consecutiveOffRouteFixes++;
      if (_consecutiveOffRouteFixes >= offRouteSustainedFixes) {
        final now = _clock();
        final cooldownExpired =
            _lastRerouteAt == null ||
            now.difference(_lastRerouteAt!) >= rerouteCooldown;

        _emit(
          _state.copyWith(
            phase: NavigationPhase.offRoute,
            liveLocation: snapshot,
            distanceToDestinationMeters: distanceToDest,
            offRouteDistanceMeters: crossTrack.distanceMeters,
          ),
        );
        await _announceAuto(
          key: 'off_route',
          text: 'You appear to be off the planned route.',
        );

        if (cooldownExpired && _state.phase == NavigationPhase.offRoute) {
          _lastRerouteAt = now;
          _emit(
            _state.copyWith(
              source: SelectedPlace(
                label: 'Current location',
                coordinate: current,
                isCurrentLocation: true,
              ),
            ),
          );
          await calculateRoute(isReroute: true);
        }
        return;
      }
    } else {
      _consecutiveOffRouteFixes = 0;
    }

    // Advance segment index monotonically along the forward window only when
    // reasonably close to the planned path (prevents noisy GPS backward jumps).
    if (forwardMatch.distanceMeters <= offRouteThresholdMeters &&
        forwardMatch.segmentIndex >= _currentSegmentIndex) {
      _currentSegmentIndex = forwardMatch.segmentIndex;
    }

    final remaining = _remainingDistanceAlongPolyline(
      _currentSegmentIndex,
      forwardMatch.segmentIndex == _currentSegmentIndex
          ? forwardMatch.projection
          : route.geometry[_currentSegmentIndex],
      route.geometry,
    );

    final nextPhase =
        _state.phase == NavigationPhase.gpsSignalUnavailable ||
            _state.phase == NavigationPhase.offRoute
        ? NavigationPhase.navigating
        : _state.phase;

    if (!hasMetadata) {
      _emit(
        _state.copyWith(
          phase: nextPhase,
          liveLocation: snapshot,
          remainingDistanceMeters: remaining,
          clearDistanceToNextManeuver: true,
          distanceToDestinationMeters: distanceToDest,
          clearOffRouteDistance: true,
          statusNotice: missingManeuverMetadataNotice,
        ),
      );
      return;
    }

    // Exact geometry-indexed maneuver progression & advance/immediate prompts.
    var stepIndex = _state.currentStepIndex.clamp(0, route.steps.length - 1);
    while (stepIndex < route.steps.length - 1) {
      final stepEndIdx = route.steps[stepIndex].endWayPointIndex!;
      if (_currentSegmentIndex >= stepEndIdx) {
        stepIndex++;
      } else {
        break;
      }
    }

    double? distanceToNext;
    String? pendingAnnouncementKey;
    String? pendingAnnouncementText;

    if (stepIndex < route.steps.length - 1) {
      final nextStep = route.steps[stepIndex + 1];
      final nextStartIdx = nextStep.startWayPointIndex!;
      distanceToNext = _distanceAlongPolylineToIndex(
        _currentSegmentIndex,
        forwardMatch.segmentIndex == _currentSegmentIndex
            ? forwardMatch.projection
            : route.geometry[_currentSegmentIndex],
        nextStartIdx,
        route.geometry,
      );

      if (distanceToNext <= immediateAnnouncementDistanceMeters) {
        final key = 'step_${stepIndex + 1}_immediate';
        if (_spokenStepAnnouncements.add(key)) {
          pendingAnnouncementKey = key;
          pendingAnnouncementText = nextStep.instruction;
          stepIndex = stepIndex + 1;
        }
      } else if (distanceToNext <= advanceAnnouncementDistanceMeters) {
        final key = 'step_${stepIndex + 1}_advance';
        if (_spokenStepAnnouncements.add(key)) {
          pendingAnnouncementKey = key;
          pendingAnnouncementText =
              'In ${formatNavigationDistance(distanceToNext)}, '
              '${nextStep.instruction}';
        }
      }
    }

    _emit(
      _state.copyWith(
        phase: nextPhase,
        liveLocation: snapshot,
        currentStepIndex: stepIndex,
        remainingDistanceMeters: remaining,
        distanceToNextManeuverMeters: distanceToNext,
        clearDistanceToNextManeuver: distanceToNext == null,
        distanceToDestinationMeters: distanceToDest,
        clearOffRouteDistance: true,
        clearStatusNotice: true,
      ),
    );

    if (pendingAnnouncementKey != null && pendingAnnouncementText != null) {
      await _announceAuto(
        key: pendingAnnouncementKey,
        text: pendingAnnouncementText,
      );
    }
  }

  int _forwardWindowEnd(
    ComputedRoute route,
    int stepIndex,
    int lastSegmentIndex,
  ) {
    final safeStep = stepIndex.clamp(0, route.steps.length - 1);
    final nextStepIndex = math.min(route.steps.length - 1, safeStep + 1);
    final nextEnd =
        route.steps[nextStepIndex].endWayPointIndex ?? lastSegmentIndex;
    return math.min(
      lastSegmentIndex,
      math.max(_currentSegmentIndex + 4, nextEnd),
    );
  }

  Future<void> _enterGpsUnavailable() async {
    if (_state.phase == NavigationPhase.gpsSignalUnavailable) {
      return;
    }
    _emit(
      _state.copyWith(
        phase: NavigationPhase.gpsSignalUnavailable,
        statusNotice:
            'GPS accuracy is low or signal is stale. Navigation guidance is paused.',
      ),
    );
    await _announceAuto(
      key: 'gps_low_accuracy',
      text: 'GPS accuracy is low. Navigation guidance is paused.',
    );
  }

  void _startPositionStream() {
    _stopPositionStream();
    final streamProvider = _positionStream;
    if (streamProvider == null) {
      return;
    }
    _positionSubscription = streamProvider.watchPosition().listen(
      (snapshot) {
        unawaited(handlePositionUpdate(snapshot));
      },
      onError: (_) {
        unawaited(_enterGpsUnavailable());
      },
    );
  }

  void _stopPositionStream() {
    final sub = _positionSubscription;
    _positionSubscription = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
  }

  Future<void> _announceAuto({
    required String key,
    required String text,
  }) async {
    if (_disposed ||
        _state.isMuted ||
        !_state.audioAlertsEnabled ||
        _speechCoordinator == null ||
        _lastAutoAnnouncementKey == key) {
      return;
    }
    _lastAutoAnnouncementKey = key;
    _emit(_state.copyWith(lastSpokenGuidance: text));
    await _speechCoordinator.speak(
      SpeechRequest(
        owner: SpeechOwner.environmental,
        priority: SpeechPriority.automatic,
        interrupt: false,
        text: text,
      ),
    );
  }

  Future<void> _stopSpeech() async {
    final coordinator = _speechCoordinator;
    if (coordinator == null) {
      return;
    }
    await coordinator.stopForOwner(SpeechOwner.environmental);
  }

  void _emit(NavigationState next) {
    if (_disposed) {
      return;
    }
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _stopPositionStream();
    final coordinator = _speechCoordinator;
    if (coordinator != null) {
      unawaited(coordinator.stopForOwner(SpeechOwner.environmental));
    }
    super.dispose();
  }

  static double _haversineMeters(GeoCoordinate a, GeoCoordinate b) {
    const earthRadiusMeters = 6371000.0;
    final lat1 = a.latitude * math.pi / 180;
    final lat2 = b.latitude * math.pi / 180;
    final dLat = (b.latitude - a.latitude) * math.pi / 180;
    final dLon = (b.longitude - a.longitude) * math.pi / 180;
    final sinDLat = math.sin(dLat / 2);
    final sinDLon = math.sin(dLon / 2);
    final h =
        sinDLat * sinDLat + math.cos(lat1) * math.cos(lat2) * sinDLon * sinDLon;
    final c = 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
    return earthRadiusMeters * c;
  }

  static _PolylineMatch _nearestPointOnPolyline(
    GeoCoordinate point,
    List<GeoCoordinate> polyline, {
    int startSegment = 0,
    int? endSegment,
  }) {
    if (polyline.length == 1) {
      return _PolylineMatch(
        segmentIndex: 0,
        projection: polyline.first,
        distanceMeters: _haversineMeters(point, polyline.first),
      );
    }

    final maxSeg = polyline.length - 2;
    final from = startSegment.clamp(0, maxSeg);
    final to = (endSegment ?? maxSeg).clamp(from, maxSeg);

    var bestDistance = double.infinity;
    var bestSegment = from;
    var bestProjection = polyline[from];

    for (var i = from; i <= to; i++) {
      final a = polyline[i];
      final b = polyline[i + 1];
      final refLatRad = ((a.latitude + b.latitude) / 2) * math.pi / 180;
      final metersPerDegLat = 111320.0;
      final metersPerDegLon = 111320.0 * math.cos(refLatRad);

      final bx = (b.longitude - a.longitude) * metersPerDegLon;
      final by = (b.latitude - a.latitude) * metersPerDegLat;
      final px = (point.longitude - a.longitude) * metersPerDegLon;
      final py = (point.latitude - a.latitude) * metersPerDegLat;
      final lenSq = bx * bx + by * by;
      final t = lenSq == 0
          ? 0.0
          : ((px * bx + py * by) / lenSq).clamp(0.0, 1.0);

      final proj = GeoCoordinate(
        latitude: a.latitude + (b.latitude - a.latitude) * t,
        longitude: a.longitude + (b.longitude - a.longitude) * t,
      );
      final d = _haversineMeters(point, proj);
      if (d < bestDistance) {
        bestDistance = d;
        bestSegment = i;
        bestProjection = proj;
      }
    }

    return _PolylineMatch(
      segmentIndex: bestSegment,
      projection: bestProjection,
      distanceMeters: bestDistance,
    );
  }

  static double _distanceAlongPolylineToIndex(
    int segmentIndex,
    GeoCoordinate projection,
    int targetPointIndex,
    List<GeoCoordinate> polyline,
  ) {
    final safeTarget = targetPointIndex.clamp(0, polyline.length - 1);
    if (segmentIndex >= safeTarget) {
      return 0;
    }
    final nextIdx = (segmentIndex + 1).clamp(0, safeTarget);
    var total = _haversineMeters(projection, polyline[nextIdx]);
    for (var i = nextIdx; i < safeTarget; i++) {
      total += _haversineMeters(polyline[i], polyline[i + 1]);
    }
    return total;
  }

  static double _remainingDistanceAlongPolyline(
    int segmentIndex,
    GeoCoordinate projection,
    List<GeoCoordinate> polyline,
  ) {
    if (polyline.length < 2) {
      return 0;
    }
    final nextIndex = (segmentIndex + 1).clamp(0, polyline.length - 1);
    var total = _haversineMeters(projection, polyline[nextIndex]);
    for (var i = nextIndex; i < polyline.length - 1; i++) {
      total += _haversineMeters(polyline[i], polyline[i + 1]);
    }
    return total;
  }
}

class _PolylineMatch {
  const _PolylineMatch({
    required this.segmentIndex,
    required this.projection,
    required this.distanceMeters,
  });

  final int segmentIndex;
  final GeoCoordinate projection;
  final double distanceMeters;
}

extension on ComputedRoute {
  String get hasStepsWithoutMetadataNotice => steps.isNotEmpty
      ? NavigationController.missingManeuverMetadataNotice
      : '';
}
