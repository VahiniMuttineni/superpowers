import 'package:flutter/foundation.dart';

import '../../../core/services/destination_search_service.dart';
import '../../../core/services/routing_service.dart';
import 'location_models.dart';

/// Explicit state machine for foreground assistive navigation.
enum NavigationPhase {
  idle,
  calculatingRoute,
  routeReady,
  navigating,
  paused,
  gpsSignalUnavailable,
  offRoute,
  rerouting,
  arrived,
  error,
}

/// Identifies which search field is active in the navigation search panel.
enum NavigationSearchTarget { source, destination }

/// Ephemeral selected place for route origin or destination.
///
/// Never persisted to disk or PostgreSQL.
@immutable
class SelectedPlace {
  const SelectedPlace({
    required this.label,
    required this.coordinate,
    this.isCurrentLocation = false,
    this.isMockData = false,
    this.attribution,
  });

  final String label;
  final GeoCoordinate coordinate;
  final bool isCurrentLocation;
  final bool isMockData;
  final String? attribution;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SelectedPlace &&
          other.label == label &&
          other.coordinate == coordinate &&
          other.isCurrentLocation == isCurrentLocation &&
          other.isMockData == isMockData;

  @override
  int get hashCode =>
      Object.hash(label, coordinate, isCurrentLocation, isMockData);
}

/// Immutable snapshot of navigation search, routing, and guidance state.
@immutable
class NavigationState {
  const NavigationState({
    this.phase = NavigationPhase.idle,
    this.mode = RoutingMode.walking,
    this.source,
    this.destination,
    this.route,
    this.activeSearchTarget,
    this.isSearching = false,
    this.searchResults = const <DestinationResult>[],
    this.searchHasRun = false,
    this.searchErrorMessage,
    this.searchUnavailableMessage,
    this.currentStepIndex = 0,
    this.remainingDistanceMeters,
    this.distanceToNextManeuverMeters,
    this.distanceToDestinationMeters,
    this.offRouteDistanceMeters,
    this.liveLocation,
    this.isMuted = false,
    this.audioAlertsEnabled = true,
    this.errorMessage,
    this.statusNotice,
    this.lastSpokenGuidance,
  });

  final NavigationPhase phase;
  final RoutingMode mode;
  final SelectedPlace? source;
  final SelectedPlace? destination;
  final ComputedRoute? route;

  final NavigationSearchTarget? activeSearchTarget;
  final bool isSearching;
  final List<DestinationResult> searchResults;
  final bool searchHasRun;
  final String? searchErrorMessage;
  final String? searchUnavailableMessage;

  final int currentStepIndex;
  final double? remainingDistanceMeters;
  final double? distanceToNextManeuverMeters;
  final double? distanceToDestinationMeters;
  final double? offRouteDistanceMeters;
  final LocationSnapshot? liveLocation;
  final bool isMuted;
  final bool audioAlertsEnabled;
  final String? errorMessage;
  final String? statusNotice;
  final String? lastSpokenGuidance;

  /// `true` only when the active [route] provides validated, monotonically
  /// ordered waypoint indices for every instruction (`way_points`).
  ///
  /// Navigation must never fabricate maneuver positions or turn distances when
  /// this metadata is absent.
  bool get hasVerifiedManeuverGeometry =>
      route?.hasVerifiedManeuverGeometry ?? false;

  bool get canCalculateRoute =>
      source != null &&
      destination != null &&
      source!.coordinate.isValid &&
      destination!.coordinate.isValid &&
      phase != NavigationPhase.calculatingRoute &&
      phase != NavigationPhase.rerouting;

  bool get isActiveSession =>
      phase == NavigationPhase.navigating ||
      phase == NavigationPhase.paused ||
      phase == NavigationPhase.gpsSignalUnavailable ||
      phase == NavigationPhase.offRoute ||
      phase == NavigationPhase.rerouting;

  RouteInstruction? get currentInstruction {
    final activeRoute = route;
    if (activeRoute == null || activeRoute.steps.isEmpty) {
      return null;
    }
    final safeIndex = currentStepIndex.clamp(0, activeRoute.steps.length - 1);
    return activeRoute.steps[safeIndex];
  }

  NavigationState copyWith({
    NavigationPhase? phase,
    RoutingMode? mode,
    SelectedPlace? source,
    bool clearSource = false,
    SelectedPlace? destination,
    bool clearDestination = false,
    ComputedRoute? route,
    bool clearRoute = false,
    NavigationSearchTarget? activeSearchTarget,
    bool clearActiveSearchTarget = false,
    bool? isSearching,
    List<DestinationResult>? searchResults,
    bool? searchHasRun,
    String? searchErrorMessage,
    bool clearSearchError = false,
    String? searchUnavailableMessage,
    bool clearSearchUnavailable = false,
    int? currentStepIndex,
    double? remainingDistanceMeters,
    bool clearRemainingDistance = false,
    double? distanceToNextManeuverMeters,
    bool clearDistanceToNextManeuver = false,
    double? distanceToDestinationMeters,
    bool clearDistanceToDestination = false,
    double? offRouteDistanceMeters,
    bool clearOffRouteDistance = false,
    LocationSnapshot? liveLocation,
    bool clearLiveLocation = false,
    bool? isMuted,
    bool? audioAlertsEnabled,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? statusNotice,
    bool clearStatusNotice = false,
    String? lastSpokenGuidance,
    bool clearLastSpokenGuidance = false,
  }) {
    return NavigationState(
      phase: phase ?? this.phase,
      mode: mode ?? this.mode,
      source: clearSource ? null : (source ?? this.source),
      destination: clearDestination ? null : (destination ?? this.destination),
      route: clearRoute ? null : (route ?? this.route),
      activeSearchTarget: clearActiveSearchTarget
          ? null
          : (activeSearchTarget ?? this.activeSearchTarget),
      isSearching: isSearching ?? this.isSearching,
      searchResults: searchResults ?? this.searchResults,
      searchHasRun: searchHasRun ?? this.searchHasRun,
      searchErrorMessage: clearSearchError
          ? null
          : (searchErrorMessage ?? this.searchErrorMessage),
      searchUnavailableMessage: clearSearchUnavailable
          ? null
          : (searchUnavailableMessage ?? this.searchUnavailableMessage),
      currentStepIndex: currentStepIndex ?? this.currentStepIndex,
      remainingDistanceMeters: clearRemainingDistance
          ? null
          : (remainingDistanceMeters ?? this.remainingDistanceMeters),
      distanceToNextManeuverMeters: clearDistanceToNextManeuver
          ? null
          : (distanceToNextManeuverMeters ?? this.distanceToNextManeuverMeters),
      distanceToDestinationMeters: clearDistanceToDestination
          ? null
          : (distanceToDestinationMeters ?? this.distanceToDestinationMeters),
      offRouteDistanceMeters: clearOffRouteDistance
          ? null
          : (offRouteDistanceMeters ?? this.offRouteDistanceMeters),
      liveLocation: clearLiveLocation
          ? null
          : (liveLocation ?? this.liveLocation),
      isMuted: isMuted ?? this.isMuted,
      audioAlertsEnabled: audioAlertsEnabled ?? this.audioAlertsEnabled,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      statusNotice: clearStatusNotice
          ? null
          : (statusNotice ?? this.statusNotice),
      lastSpokenGuidance: clearLastSpokenGuidance
          ? null
          : (lastSpokenGuidance ?? this.lastSpokenGuidance),
    );
  }
}

/// Human-friendly distance formatting for assistive display and speech.
String formatNavigationDistance(double meters) {
  if (!meters.isFinite || meters < 0) {
    return '—';
  }
  if (meters >= 1000) {
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }
  return '${meters.round()} m';
}

/// Human-friendly duration formatting for assistive display.
String formatNavigationDuration(double seconds) {
  if (!seconds.isFinite || seconds < 0) {
    return '—';
  }
  final totalMinutes = (seconds / 60).round();
  if (totalMinutes < 1) {
    return '< 1 min';
  }
  if (totalMinutes >= 60) {
    final hours = totalMinutes ~/ 60;
    final mins = totalMinutes % 60;
    return mins == 0 ? '$hours hr' : '$hours hr $mins min';
  }
  return '$totalMinutes min';
}
