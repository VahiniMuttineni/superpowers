import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/environmental_state.dart';
import '../models/location_models.dart';
import '../models/weather_models.dart';
import '../services/environmental_alert_service.dart';
import '../services/geolocator_location_service.dart';
import '../services/location_service.dart';
import '../services/motion_sensor_service.dart';
import '../services/open_meteo_weather_service.dart';
import '../services/weather_service.dart';

/// Orchestrates Member 4's environmental services and exposes explicit
/// `loading`, `success`, `error`, and `unavailable` states.
///
/// Accepts plain primitive alert/sensory booleans so this controller remains
/// independent of Member 1's `PreferencesService`.
class EnvironmentalController extends ChangeNotifier {
  EnvironmentalController({
    required this._locationService,
    required this._weatherService,
    EnvironmentalAlertService? alertService,
    this._motionSensorService,
    bool audioAlertsEnabled = true,
    bool hapticAlertsEnabled = true,
    bool visualAlertsEnabled = true,
    bool sensoryFriendlyMode = false,
  }) : _customAlertService = alertService,
       _state = EnvironmentalState(
         audioAlertsEnabled: audioAlertsEnabled,
         hapticAlertsEnabled: hapticAlertsEnabled,
         visualAlertsEnabled: visualAlertsEnabled,
         sensoryFriendlyMode: sensoryFriendlyMode,
       );

  final LocationService _locationService;
  final WeatherService _weatherService;
  final EnvironmentalAlertService? _customAlertService;
  final MotionSensorService? _motionSensorService;

  EnvironmentalState _state;
  WeatherReport? _lastSuccessfulWeather;
  StreamSubscription<dynamic>? _motionSubscription;
  bool _disposed = false;

  EnvironmentalState get state => _state;

  /// True when wired to the live Open-Meteo HTTPS adapter.
  bool get isLiveWeatherProvider => _weatherService is OpenMeteoWeatherService;

  /// Human-readable provider label displayed near weather observations.
  String get weatherProviderLabel =>
      isLiveWeatherProvider ? 'Open-Meteo' : 'mock provider';

  /// CC BY 4.0 attribution text required for live Open-Meteo data.
  String? get weatherAttributionText =>
      isLiveWeatherProvider ? OpenMeteoWeatherService.attributionText : null;

  /// True when the active location service can open OS settings screens.
  bool get supportsLocationSettings =>
      _locationService is LocationSettingsCapable;

  /// Attempts to open device location settings where supported.
  Future<bool> openLocationSettings() async {
    final service = _locationService;
    if (service is LocationSettingsCapable) {
      return (service as LocationSettingsCapable).openLocationSettings();
    }
    return false;
  }

  /// Attempts to open app settings where supported.
  Future<bool> openAppSettings() async {
    final service = _locationService;
    if (service is LocationSettingsCapable) {
      return (service as LocationSettingsCapable).openAppSettings();
    }
    return false;
  }

  EnvironmentalAlertService get _alertService =>
      _customAlertService ??
      RuleBasedEnvironmentalAlertService(
        sensoryFriendlyMode: _state.sensoryFriendlyMode,
      );

  /// Requests foreground location permission when currently `denied` (never
  /// bypassing OS/browser consent) and refreshes weather/advisories on grant.
  Future<void> requestLocationAndRefresh() async {
    _emit(
      _state.copyWith(
        status: EnvironmentalStatus.loading,
        clearErrorMessage: true,
        clearUnavailableMessage: true,
      ),
    );

    await _startMotionListenerIfNeeded();
    if (_disposed) {
      return;
    }

    try {
      // Calling getCurrentLocation() directly lets GeolocatorLocationService
      // prompt once when permission is `denied` (Chrome's initial `prompt`).
      final location = await _locationService.getCurrentLocation();
      if (_disposed) {
        return;
      }
      if (location == null) {
        await refresh();
        return;
      }
      final permission = await _locationService.checkPermission();
      if (_disposed) {
        return;
      }
      await _loadWeatherAndEmit(
        permission: permission,
        location: location,
      );
    } on LocationServiceException catch (e) {
      if (_disposed) {
        return;
      }
      _emit(
        _state.copyWith(
          status: EnvironmentalStatus.error,
          errorMessage: e.message,
          clearUnavailableMessage: true,
        ),
      );
    } catch (_) {
      if (_disposed) {
        return;
      }
      await refresh();
    }
  }

  Future<void> _loadWeatherAndEmit({
    required LocationPermissionState permission,
    required LocationSnapshot location,
  }) async {
    if (!location.hasValidCoordinates) {
      _emit(
        _state.copyWith(
          status: EnvironmentalStatus.error,
          permissionState: permission,
          clearLocation: true,
          alerts: const [],
          errorMessage: 'Received invalid location coordinates.',
        ),
      );
      return;
    }

    WeatherReport report;
    try {
      report = await _weatherService.fetchWeather(location);
    } on WeatherServiceException catch (e) {
      final cached = _lastSuccessfulWeather;
      if (cached != null) {
        final staleReport = cached.copyWith(isStale: true);
        _emit(
          _state.copyWith(
            status: EnvironmentalStatus.success,
            permissionState: permission,
            location: location,
            weather: staleReport,
            alerts: _alertService.evaluate(
              staleReport,
              motion: _state.motion,
            ),
            errorMessage: e.message,
            clearUnavailableMessage: true,
          ),
        );
        return;
      }
      _emit(
        _state.copyWith(
          status: EnvironmentalStatus.error,
          permissionState: permission,
          location: location,
          clearWeather: true,
          alerts: const [],
          errorMessage: e.message,
          clearUnavailableMessage: true,
        ),
      );
      return;
    }

    if (_disposed) {
      return;
    }

    if (!report.hasValidRanges) {
      _emit(
        _state.copyWith(
          status: EnvironmentalStatus.error,
          permissionState: permission,
          location: location,
          clearWeather: true,
          alerts: const [],
          errorMessage:
              'Received out-of-range weather data. Please retry shortly.',
        ),
      );
      return;
    }

    _lastSuccessfulWeather = report;
    final alerts = _alertService.evaluate(report, motion: _state.motion);

    _emit(
      _state.copyWith(
        status: EnvironmentalStatus.success,
        permissionState: permission,
        location: location,
        weather: report,
        alerts: alerts,
        clearErrorMessage: true,
        clearUnavailableMessage: true,
      ),
    );
  }

  /// Loads permission, ephemeral location, weather, alerts, and optional
  /// motion stream state.
  Future<void> refresh() async {
    _emit(
      _state.copyWith(
        status: EnvironmentalStatus.loading,
        clearErrorMessage: true,
        clearUnavailableMessage: true,
      ),
    );

    await _startMotionListenerIfNeeded();
    if (_disposed) {
      return;
    }

    try {
      final permission = await _locationService.checkPermission();
      if (_disposed) {
        return;
      }

      if (permission != LocationPermissionState.granted) {
        final (
          EnvironmentalStatus status,
          String message,
        ) = switch (permission) {
          LocationPermissionState.unavailable => (
            EnvironmentalStatus.unavailable,
            'Location services are not available on this device or browser.',
          ),
          LocationPermissionState.serviceDisabled => (
            EnvironmentalStatus.unavailable,
            'Device location is turned off. Enable location and retry.',
          ),
          LocationPermissionState.deniedForever => (
            EnvironmentalStatus.error,
            'Location permission is permanently denied. Update app settings to enable local weather.',
          ),
          LocationPermissionState.denied => (
            EnvironmentalStatus.error,
            'Location permission was denied. Grant access and retry.',
          ),
          LocationPermissionState.granted => (
            EnvironmentalStatus.success,
            '',
          ),
        };

        _emit(
          _state.copyWith(
            status: status,
            permissionState: permission,
            clearLocation: true,
            alerts: const [],
            errorMessage: status == EnvironmentalStatus.error ? message : null,
            unavailableMessage: status == EnvironmentalStatus.unavailable
                ? message
                : null,
          ),
        );
        return;
      }

      final location = await _locationService.getCurrentLocation();
      if (_disposed) {
        return;
      }

      if (location == null) {
        _emit(
          _state.copyWith(
            status: EnvironmentalStatus.unavailable,
            permissionState: permission,
            clearLocation: true,
            alerts: const [],
            unavailableMessage:
                'No recent location reading is available yet. Retry to check again.',
          ),
        );
        return;
      }

      if (!location.hasValidCoordinates) {
        _emit(
          _state.copyWith(
            status: EnvironmentalStatus.error,
            permissionState: permission,
            clearLocation: true,
            alerts: const [],
            errorMessage: 'Received invalid location coordinates.',
          ),
        );
        return;
      }

      WeatherReport report;
      try {
        report = await _weatherService.fetchWeather(location);
      } on WeatherServiceException catch (e) {
        final cached = _lastSuccessfulWeather;
        if (cached != null) {
          final staleReport = cached.copyWith(isStale: true);
          _emit(
            _state.copyWith(
              status: EnvironmentalStatus.success,
              permissionState: permission,
              location: location,
              weather: staleReport,
              alerts: _alertService.evaluate(
                staleReport,
                motion: _state.motion,
              ),
              errorMessage: e.message,
              clearUnavailableMessage: true,
            ),
          );
          return;
        }
        _emit(
          _state.copyWith(
            status: EnvironmentalStatus.error,
            permissionState: permission,
            location: location,
            clearWeather: true,
            alerts: const [],
            errorMessage: e.message,
            clearUnavailableMessage: true,
          ),
        );
        return;
      }

      if (_disposed) {
        return;
      }

      if (!report.hasValidRanges) {
        _emit(
          _state.copyWith(
            status: EnvironmentalStatus.error,
            permissionState: permission,
            location: location,
            clearWeather: true,
            alerts: const [],
            errorMessage:
                'Received out-of-range weather data. Please retry shortly.',
          ),
        );
        return;
      }

      _lastSuccessfulWeather = report;
      final alerts = _alertService.evaluate(report, motion: _state.motion);

      _emit(
        _state.copyWith(
          status: EnvironmentalStatus.success,
          permissionState: permission,
          location: location,
          weather: report,
          alerts: alerts,
          clearErrorMessage: true,
          clearUnavailableMessage: true,
        ),
      );
    } on LocationServiceException catch (e) {
      _emit(
        _state.copyWith(
          status: EnvironmentalStatus.error,
          errorMessage: e.message,
          clearUnavailableMessage: true,
        ),
      );
    } catch (_) {
      _emit(
        _state.copyWith(
          status: EnvironmentalStatus.error,
          errorMessage:
              'Something went wrong while loading environmental data. Retry to try again.',
          clearUnavailableMessage: true,
        ),
      );
    }
  }

  /// Updates plain alert/sensory flags and re-evaluates existing alerts.
  void updateAlertPreferences({
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
    bool? sensoryFriendlyMode,
  }) {
    final next = _state.copyWith(
      audioAlertsEnabled: audioAlertsEnabled,
      hapticAlertsEnabled: hapticAlertsEnabled,
      visualAlertsEnabled: visualAlertsEnabled,
      sensoryFriendlyMode: sensoryFriendlyMode,
    );
    _state = next;

    final currentWeather = _state.weather;
    if (currentWeather != null) {
      _state = _state.copyWith(
        alerts: _alertService.evaluate(currentWeather, motion: _state.motion),
      );
    }
    _safeNotify();
  }

  /// Updates the scenario on a [MockWeatherService] and refreshes.
  Future<void> selectMockWeatherScenario(MockWeatherScenario scenario) async {
    final service = _weatherService;
    if (service is MockWeatherService) {
      service.scenario = scenario;
      await refresh();
    }
  }

  /// Updates the permission state on a [MockLocationService] and refreshes.
  Future<void> selectMockLocationPermission(
    LocationPermissionState permission,
  ) async {
    final service = _locationService;
    if (service is MockLocationService) {
      service.permissionState = permission;
      await refresh();
    }
  }

  Future<void> _startMotionListenerIfNeeded() async {
    final motionService = _motionSensorService;
    if (motionService == null) {
      _state = _state.copyWith(
        motionStatus: MotionSensorStatus.unavailable,
        clearMotion: true,
      );
      return;
    }

    if (_motionSubscription != null) {
      return;
    }

    try {
      final available = await motionService.isAvailable();
      if (_disposed) {
        return;
      }
      if (!available) {
        _state = _state.copyWith(
          motionStatus: MotionSensorStatus.unavailable,
          clearMotion: true,
        );
        return;
      }

      _motionSubscription = motionService.watchMotion().listen(
        (snapshot) {
          if (_disposed) {
            return;
          }
          final currentWeather = _state.weather;
          _emit(
            _state.copyWith(
              motionStatus: MotionSensorStatus.active,
              motion: snapshot,
              alerts: currentWeather == null
                  ? _state.alerts
                  : _alertService.evaluate(currentWeather, motion: snapshot),
            ),
          );
        },
        onError: (_) {
          if (_disposed) {
            return;
          }
          _emit(
            _state.copyWith(
              motionStatus: MotionSensorStatus.error,
              clearMotion: true,
            ),
          );
        },
      );
    } catch (_) {
      _state = _state.copyWith(
        motionStatus: MotionSensorStatus.error,
        clearMotion: true,
      );
    }
  }

  void _emit(EnvironmentalState next) {
    _state = next;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _motionSubscription?.cancel();
    _motionSubscription = null;
    super.dispose();
  }
}
