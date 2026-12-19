/// Foreground location permission state matching the documented
/// `LocationService` contract.
enum LocationPermissionState {
  granted,
  denied,
  deniedForever,
  serviceDisabled,
  unavailable,
}

/// Ephemeral in-memory location reading.
///
/// Precise location history must never be persisted to local storage or
/// PostgreSQL by default.
class LocationSnapshot {
  const LocationSnapshot({
    required this.latitude,
    required this.longitude,
    this.accuracyMeters,
    required this.capturedAt,
  });

  /// Latitude in decimal degrees (`-90` to `90`).
  final double latitude;

  /// Longitude in decimal degrees (`-180` to `180`).
  final double longitude;

  /// Optional horizontal accuracy radius in meters.
  final double? accuracyMeters;

  /// UTC or local timestamp when this reading was captured.
  final DateTime capturedAt;

  /// Whether coordinates are finite and within valid geographic bounds.
  bool get hasValidCoordinates =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is LocationSnapshot &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.accuracyMeters == accuracyMeters &&
        other.capturedAt == capturedAt;
  }

  @override
  int get hashCode =>
      Object.hash(latitude, longitude, accuracyMeters, capturedAt);
}
