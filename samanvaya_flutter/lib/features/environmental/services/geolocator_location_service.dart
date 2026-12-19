import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../models/location_models.dart';
import 'location_service.dart';

/// Abstraction over static `Geolocator` calls so unit tests exercise all
/// permission, GPS-off, timeout, and settings paths without hardware.
abstract interface class GeolocatorGateway {
  Future<bool> isLocationServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<Position> getCurrentPosition({required Duration timeout});
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
}

class _RealGeolocatorGateway implements GeolocatorGateway {
  const _RealGeolocatorGateway();

  @override
  Future<bool> isLocationServiceEnabled() =>
      Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() =>
      Geolocator.requestPermission();

  @override
  Future<Position> getCurrentPosition({required Duration timeout}) {
    return Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: timeout,
      ),
    );
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

/// Optional settings-launcher capability exposed by foreground GPS adapters.
abstract interface class LocationSettingsCapable {
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
}

/// Real foreground-only [LocationService] backed by `geolocator: ^14.2.0`.
///
/// Privacy guarantees:
/// - Foreground location only (no background tracking).
/// - Keeps only the single latest reading ephemeral in memory.
/// - Never persists coordinates or location history to storage.
class GeolocatorLocationService
    implements LocationService, LocationSettingsCapable {
  GeolocatorLocationService({
    GeolocatorGateway? gateway,
    this.timeout = const Duration(seconds: 8),
    this.requestPermissionIfDenied = true,
  }) : _gateway = gateway ?? const _RealGeolocatorGateway();

  final GeolocatorGateway _gateway;

  /// Timeout applied to foreground GPS acquisition.
  final Duration timeout;

  /// Whether `getCurrentLocation()` prompts once when permission is `denied`.
  final bool requestPermissionIfDenied;

  /// Ephemeral single last reading kept only in memory for offline resilience.
  LocationSnapshot? _lastEphemeralLocation;

  @override
  Future<LocationPermissionState> checkPermission() async {
    try {
      final serviceEnabled = await _gateway.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _lastEphemeralLocation = null;
        return LocationPermissionState.serviceDisabled;
      }

      final permission = await _gateway.checkPermission();
      final mapped = _mapPermission(permission);
      if (mapped != LocationPermissionState.granted) {
        _lastEphemeralLocation = null;
      }
      return mapped;
    } on MissingPluginException {
      return LocationPermissionState.unavailable;
    } on UnsupportedError {
      return LocationPermissionState.unavailable;
    } on PlatformException {
      return LocationPermissionState.unavailable;
    } catch (_) {
      return LocationPermissionState.unavailable;
    }
  }

  @override
  Future<LocationSnapshot?> getCurrentLocation() async {
    try {
      final serviceEnabled = await _gateway.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _lastEphemeralLocation = null;
        return null;
      }

      var permission = await _gateway.checkPermission();
      if (permission == LocationPermission.denied &&
          requestPermissionIfDenied) {
        permission = await _gateway.requestPermission();
      }

      final mapped = _mapPermission(permission);
      if (mapped != LocationPermissionState.granted) {
        _lastEphemeralLocation = null;
        return null;
      }

      final position = await _gateway.getCurrentPosition(timeout: timeout);
      final snapshot = LocationSnapshot(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracyMeters: position.accuracy.isFinite ? position.accuracy : null,
        capturedAt: position.timestamp.toUtc(),
      );
      if (!snapshot.hasValidCoordinates) {
        throw const LocationServiceException(
          'Received invalid coordinates from device location service.',
        );
      }

      _lastEphemeralLocation = snapshot;
      return snapshot;
    } on LocationServiceException {
      rethrow;
    } on TimeoutException {
      if (_lastEphemeralLocation != null) {
        return _lastEphemeralLocation;
      }
      throw const LocationServiceException(
        'Location request timed out. Check GPS signal and retry.',
      );
    } on LocationServiceDisabledException {
      _lastEphemeralLocation = null;
      return null;
    } on PermissionDeniedException {
      _lastEphemeralLocation = null;
      return null;
    } on MissingPluginException {
      return null;
    } on UnsupportedError {
      return null;
    } catch (_) {
      if (_lastEphemeralLocation != null) {
        return _lastEphemeralLocation;
      }
      throw const LocationServiceException(
        'Could not read device location right now. Check connection or GPS and retry.',
      );
    }
  }

  @override
  Future<bool> openLocationSettings() async {
    if (kIsWeb) {
      return false;
    }
    try {
      return await _gateway.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    if (kIsWeb) {
      return false;
    }
    try {
      return await _gateway.openAppSettings();
    } catch (_) {
      return false;
    }
  }

  static LocationPermissionState _mapPermission(LocationPermission permission) {
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationPermissionState.granted,
      LocationPermission.denied => LocationPermissionState.denied,
      LocationPermission.deniedForever => LocationPermissionState.deniedForever,
      LocationPermission.unableToDetermine =>
        LocationPermissionState.unavailable,
    };
  }
}
