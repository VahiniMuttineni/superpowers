import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/environmental/models/environmental_alert.dart';
import 'package:samanvaya/features/environmental/models/motion_snapshot.dart';
import 'package:samanvaya/features/environmental/models/weather_models.dart';
import 'package:samanvaya/features/environmental/services/environmental_alert_service.dart';

void main() {
  final fixedTime = DateTime.utc(2026, 12, 19, 10, 0);

  WeatherReport report({
    double temperatureC = 24.0,
    String conditionCode = 'partly_cloudy',
    String summary = 'Mild',
    int? humidityPercent = 50,
    double? windSpeedKph = 10.0,
    bool isStale = false,
  }) {
    return WeatherReport(
      temperatureC: temperatureC,
      conditionCode: conditionCode,
      summary: summary,
      humidityPercent: humidityPercent,
      windSpeedKph: windSpeedKph,
      observedAt: fixedTime,
      isStale: isStale,
    );
  }

  group('RuleBasedEnvironmentalAlertService', () {
    const service = RuleBasedEnvironmentalAlertService();

    test('returns no alerts for pleasant fresh weather', () {
      expect(service.evaluate(report()), isEmpty);
    });

    test('emits info alert when weather report is stale', () {
      final alerts = service.evaluate(report(isStale: true));
      expect(alerts.length, 1);
      expect(alerts.first.id, 'stale_weather');
      expect(alerts.first.severity, EnvironmentalAlertSeverity.info);
    });

    test('distinguishes heat advisory and extreme heat warning', () {
      final advisory = service.evaluate(report(temperatureC: 36.0));
      expect(advisory.single.id, 'heat_advisory');
      expect(advisory.single.severity, EnvironmentalAlertSeverity.advisory);

      final warning = service.evaluate(report(temperatureC: 41.0));
      expect(warning.single.id, 'extreme_heat');
      expect(warning.single.severity, EnvironmentalAlertSeverity.warning);
    });

    test('emits cold advisory and heavy rain advisory', () {
      final cold = service.evaluate(report(temperatureC: 3.0));
      expect(cold.single.id, 'cold_advisory');
      expect(cold.single.severity, EnvironmentalAlertSeverity.advisory);

      final rain = service.evaluate(
        report(conditionCode: 'heavy_rain', windSpeedKph: 36.0),
      );
      expect(
        rain.map((a) => a.id),
        containsAll(<String>[
          'heavy_rain_advisory',
          'high_wind_advisory',
        ]),
      );
    });

    test('sorts warnings before info and respects sensoryFriendlyMode', () {
      const sensoryService = RuleBasedEnvironmentalAlertService(
        sensoryFriendlyMode: true,
      );
      final motion = MotionSnapshot(
        accelMagnitude: 16.0,
        isMoving: true,
        timestamp: fixedTime,
      );

      final alerts = sensoryService.evaluate(
        report(
          conditionCode: 'thunderstorm',
          windSpeedKph: 55.0,
          isStale: true,
        ),
        motion: motion,
      );

      expect(alerts.length, 4);
      expect(alerts[0].severity, EnvironmentalAlertSeverity.warning);
      expect(alerts[0].title, 'Storm conditions note');
      expect(alerts[1].severity, EnvironmentalAlertSeverity.warning);
      expect(alerts[1].title, 'Strong wind note');
      expect(alerts[2].severity, EnvironmentalAlertSeverity.info);
      expect(alerts[3].severity, EnvironmentalAlertSeverity.info);
    });
  });
}
