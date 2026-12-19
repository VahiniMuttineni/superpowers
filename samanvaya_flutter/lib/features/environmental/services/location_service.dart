import '../models/location_models.dart';

/// Local Dart interface for foreground location lookup (Member 4 contract).
///
/// Implementations must keep location data ephemeral in memory and must not
/// persist precise location history by default.
abstract interface class LocationService {
  Future<LocationSnapshot?> getCurrentLocation();
  Future<LocationPermissionState> checkPermission();
}

/// Configurable mock implementation for offline development and tests.
class MockLocationService implements LocationService {
  MockLocationService({
    this.permissionState = LocationPermissionState.granted,
    LocationSnapshot? sampleLocation,
    this.delay = Duration.zero,
    this.shouldThrow = false,
  }) : sampleLocation =
           sampleLocation ??
           LocationSnapshot(
             latitude: 17.3850,
             longitude: 78.4867,
             accuracyMeters: 12.0,
             capturedAt: DateTime.utc(2026, 12, 19, 10, 0),
           );

  /// Current simulated foreground permission state.
  LocationPermissionState permissionState;

  /// Sample coordinates returned when permission is granted.
  LocationSnapshot? sampleLocation;

  /// Optional artificial latency for previewing `loading` state.
  Duration delay;

  /// When true, `getCurrentLocation` throws a recoverable exception.
  bool shouldThrow;

  @override
  Future<LocationPermissionState> checkPermission() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    return permissionState;
  }

  @override
  Future<LocationSnapshot?> getCurrentLocation() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (shouldThrow) {
      throw const LocationServiceException(
        'Unable to read mock location right now.',
      );
    }
    if (permissionState != LocationPermissionState.granted) {
      return null;
    }
    return sampleLocation;
  }
}

/// Recoverable failure raised by a `LocationService` implementation.
class LocationServiceException implements Exception {
  const LocationServiceException(this.message);

  final String message;

  @override
  String toString() => 'LocationServiceException: $message';
}
