import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/environmental/models/environmental_state.dart';
import 'package:samanvaya/features/environmental/models/location_models.dart';
import 'package:samanvaya/features/environmental/models/weather_models.dart';
import 'package:samanvaya/features/environmental/providers/environmental_controller.dart';
import 'package:samanvaya/features/environmental/services/location_service.dart';
import 'package:samanvaya/features/environmental/services/motion_sensor_service.dart';
import 'package:samanvaya/features/environmental/services/weather_service.dart';

class _OutOfRangeWeatherService implements WeatherService {
  @override
  Future<WeatherReport> fetchWeather(LocationSnapshot location) async {
    return WeatherReport(
      temperatureC: 999.0,
      conditionCode: 'clear',
      summary: 'Invalid',
      observedAt: DateTime.utc(2026, 12, 19),
      isStale: false,
    );
  }
}

void main() {
  group('EnvironmentalController', () {
    test('loads location, weather, alerts, and motion snapshot', () async {
      final motion = MockMotionSensorService(available: true, isMoving: false);
      final controller = EnvironmentalController(
        locationService: MockLocationService(),
        weatherService: MockWeatherService(
          scenario: MockWeatherScenario.extremeHeat,
        ),
        motionSensorService: motion,
      );
      addTearDown(() async {
        controller.dispose();
        await motion.dispose();
      });

      await controller.refresh();
      await Future<void>.delayed(Duration.zero);

      expect(controller.state.status, EnvironmentalStatus.success);
      expect(controller.state.location, isNotNull);
      expect(controller.state.weather?.temperatureC, 41.5);
      expect(controller.state.alerts.single.id, 'extreme_heat');
      expect(controller.state.motionStatus, MotionSensorStatus.active);
    });

    test('handles denied and unavailable location permissions', () async {
      final location = MockLocationService(
        permissionState: LocationPermissionState.denied,
      );
      final controller = EnvironmentalController(
        locationService: location,
        weatherService: MockWeatherService(),
      );
      addTearDown(controller.dispose);

      await controller.refresh();
      expect(controller.state.status, EnvironmentalStatus.error);
      expect(controller.state.errorMessage, isNotNull);

      location.permissionState = LocationPermissionState.unavailable;
      await controller.refresh();
      expect(controller.state.status, EnvironmentalStatus.unavailable);
      expect(controller.state.unavailableMessage, isNotNull);
    });

    test('falls back to stale cached weather when refresh fails', () async {
      final weather = MockWeatherService(
        scenario: MockWeatherScenario.thunderstorm,
      );
      final controller = EnvironmentalController(
        locationService: MockLocationService(),
        weatherService: weather,
      );
      addTearDown(controller.dispose);

      await controller.refresh();
      expect(controller.state.status, EnvironmentalStatus.success);
      expect(controller.state.weather?.isStale, isFalse);

      weather.scenario = MockWeatherScenario.networkError;
      await controller.refresh();
      expect(controller.state.status, EnvironmentalStatus.success);
      expect(controller.state.weather?.isStale, isTrue);
      expect(
        controller.state.alerts.any((alert) => alert.id == 'stale_weather'),
        isTrue,
      );
    });

    test(
      'surfaces error when weather fails without cache or is invalid',
      () async {
        final controller = EnvironmentalController(
          locationService: MockLocationService(),
          weatherService: MockWeatherService(
            scenario: MockWeatherScenario.networkError,
          ),
        );
        addTearDown(controller.dispose);

        await controller.refresh();
        expect(controller.state.status, EnvironmentalStatus.error);
        expect(controller.state.weather, isNull);

        final invalidController = EnvironmentalController(
          locationService: MockLocationService(),
          weatherService: _OutOfRangeWeatherService(),
        );
        addTearDown(invalidController.dispose);

        await invalidController.refresh();
        expect(invalidController.state.status, EnvironmentalStatus.error);
      },
    );

    test(
      'suppresses visible alerts when visualAlertsEnabled is false',
      () async {
        final controller = EnvironmentalController(
          locationService: MockLocationService(),
          weatherService: MockWeatherService(
            scenario: MockWeatherScenario.extremeHeat,
          ),
        );
        addTearDown(controller.dispose);

        await controller.refresh();
        expect(controller.state.visibleAlerts, isNotEmpty);

        controller.updateAlertPreferences(visualAlertsEnabled: false);
        expect(controller.state.alerts, isNotEmpty);
        expect(controller.state.visibleAlerts, isEmpty);

        controller.updateAlertPreferences(
          audioAlertsEnabled: false,
          hapticAlertsEnabled: false,
        );
        expect(controller.state.allAlertChannelsDisabled, isTrue);
      },
    );

    test('handles unavailable and error motion sensors gracefully', () async {
      final unavailableMotion = MockMotionSensorService(available: false);
      final c1 = EnvironmentalController(
        locationService: MockLocationService(),
        weatherService: MockWeatherService(),
        motionSensorService: unavailableMotion,
      );
      addTearDown(() async {
        c1.dispose();
        await unavailableMotion.dispose();
      });

      await c1.refresh();
      expect(c1.state.motionStatus, MotionSensorStatus.unavailable);
      expect(c1.state.status, EnvironmentalStatus.success);

      final errorMotion = MockMotionSensorService(
        available: true,
        shouldThrowOnStream: true,
      );
      final c2 = EnvironmentalController(
        locationService: MockLocationService(),
        weatherService: MockWeatherService(),
        motionSensorService: errorMotion,
      );
      addTearDown(() async {
        c2.dispose();
        await errorMotion.dispose();
      });

      await c2.refresh();
      await Future<void>.delayed(Duration.zero);
      expect(c2.state.motionStatus, MotionSensorStatus.error);
      expect(c2.state.status, EnvironmentalStatus.success);
    });
  });
}
