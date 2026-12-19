import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:samanvaya/features/environmental/models/location_models.dart';
import 'package:samanvaya/features/environmental/services/geolocator_location_service.dart';
import 'package:samanvaya/features/environmental/services/location_service.dart';

class _FakeGeolocatorGateway implements GeolocatorGateway {
  bool serviceEnabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requestedResult = LocationPermission.whileInUse;
  Position? position;
  Object? error;
  int locationSettingsCalls = 0;
  int appSettingsCalls = 0;
  bool openLocationResult = true;
  bool openAppResult = true;

  @override
  Future<bool> isLocationServiceEnabled() async {
    if (error is MissingPluginException) {
      throw error!;
    }
    return serviceEnabled;
  }

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    permission = requestedResult;
    return requestedResult;
  }

  @override
  Future<Position> getCurrentPosition({required Duration timeout}) async {
    if (error != null) {
      throw error!;
    }
    return position ??
        Position(
          longitude: 78.4867,
          latitude: 17.3850,
          timestamp: DateTime.utc(2026, 12, 19, 12, 0),
          accuracy: 10.5,
          altitude: 0,
          altitudeAccuracy: 0,
          heading: 0,
          headingAccuracy: 0,
          speed: 0,
          speedAccuracy: 0,
        );
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsCalls++;
    return openLocationResult;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsCalls++;
    return openAppResult;
  }
}

void main() {
  group('GeolocatorLocationService', () {
    test('returns foreground coordinates when granted', () async {
      final gateway = _FakeGeolocatorGateway();
      final service = GeolocatorLocationService(gateway: gateway);

      expect(await service.checkPermission(), LocationPermissionState.granted);
      final location = await service.getCurrentLocation();
      expect(location, isNotNull);
      expect(location!.latitude, closeTo(17.3850, 0.0001));
      expect(location.longitude, closeTo(78.4867, 0.0001));
      expect(location.accuracyMeters, closeTo(10.5, 0.01));
    });

    test('handles denied, deniedForever, and GPS disabled states', () async {
      final gateway = _FakeGeolocatorGateway()..serviceEnabled = false;
      final service = GeolocatorLocationService(
        gateway: gateway,
        requestPermissionIfDenied: false,
      );

      expect(
        await service.checkPermission(),
        LocationPermissionState.serviceDisabled,
      );
      expect(await service.getCurrentLocation(), isNull);

      gateway
        ..serviceEnabled = true
        ..permission = LocationPermission.denied;
      expect(await service.checkPermission(), LocationPermissionState.denied);
      expect(await service.getCurrentLocation(), isNull);

      gateway.permission = LocationPermission.deniedForever;
      expect(
        await service.checkPermission(),
        LocationPermissionState.deniedForever,
      );
      expect(await service.getCurrentLocation(), isNull);
    });

    test(
      'requests permission once when denied and allowed by config',
      () async {
        final gateway = _FakeGeolocatorGateway()
          ..permission = LocationPermission.denied
          ..requestedResult = LocationPermission.whileInUse;
        final service = GeolocatorLocationService(gateway: gateway);

        final location = await service.getCurrentLocation();
        expect(location, isNotNull);
      },
    );

    test('handles offline fallback, timeout, and missing plugin cleanly', () async {
      final gateway = _FakeGeolocatorGateway();
      final service = GeolocatorLocationService(gateway: gateway);

      // First call caches ephemeral in-memory reading.
      final fresh = await service.getCurrentLocation();
      expect(fresh, isNotNull);

      // Subsequent timeout returns ephemeral reading while permission stays granted.
      gateway.error = TimeoutException('GPS timeout');
      final fallback = await service.getCurrentLocation();
      expect(fallback, equals(fresh));

      // Fresh service without ephemeral reading throws LocationServiceException.
      final freshService = GeolocatorLocationService(gateway: gateway);
      await expectLater(
        freshService.getCurrentLocation(),
        throwsA(isA<LocationServiceException>()),
      );

      // MissingPluginException maps to unavailable cleanly.
      gateway.error = MissingPluginException('not implemented');
      expect(
        await freshService.checkPermission(),
        LocationPermissionState.unavailable,
      );
      expect(await freshService.getCurrentLocation(), isNull);
    });

    test('delegates settings launchers to gateway', () async {
      final gateway = _FakeGeolocatorGateway();
      final service = GeolocatorLocationService(gateway: gateway);

      expect(await service.openLocationSettings(), isTrue);
      expect(await service.openAppSettings(), isTrue);
      expect(gateway.locationSettingsCalls, 1);
      expect(gateway.appSettingsCalls, 1);
    });
  });
}
