import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../../core/services/destination_search_service.dart';
import '../models/location_models.dart';

/// Feature-local foreground GPS position stream contract for active navigation.
///
/// Privacy invariants:
/// - Foreground only (no background location service).
/// - Emits ephemeral [LocationSnapshot] readings in memory only.
/// - Never persists coordinates or route history.
abstract interface class NavigationPositionStream {
  Stream<LocationSnapshot> watchPosition();
}

/// Real foreground-only [NavigationPositionStream] backed by `geolocator`.
class GeolocatorNavigationPositionStream implements NavigationPositionStream {
  const GeolocatorNavigationPositionStream({
    this.distanceFilterMeters = 3,
  });

  final int distanceFilterMeters;

  @override
  Stream<LocationSnapshot> watchPosition() {
    final settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: distanceFilterMeters,
    );
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (position) => LocationSnapshot(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy.isFinite ? position.accuracy : null,
        capturedAt: position.timestamp.toUtc(),
      ),
    );
  }
}

/// Safe real-mode placeholder for destination search when no compliant
/// server-side geocoding provider (e.g., ORS/Pelias proxy or self-hosted
/// Nominatim) is configured.
///
/// Prevents unrestricted public Nominatim requests from client devices and
/// never fabricates search results.
class UnconfiguredDestinationSearchService implements DestinationSearchService {
  const UnconfiguredDestinationSearchService();

  @override
  String get attribution => 'No compliant geocoding provider configured';

  @override
  Future<List<DestinationResult>> search(String query, {int limit = 5}) async {
    throw const DestinationSearchException(
      reason: 'unconfigured',
      message:
          'Destination search requires a compliant server-side geocoding '
          'provider (public Nominatim is disabled in live mode). '
          'Switch to mock mode to preview search fixtures.',
    );
  }
}
