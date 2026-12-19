import '../models/environmental_alert.dart';
import '../models/motion_snapshot.dart';
import '../models/weather_models.dart';

/// Pure local computation contract for evaluating environmental advisories
/// (Member 4 contract).
abstract interface class EnvironmentalAlertService {
  List<EnvironmentalAlert> evaluate(
    WeatherReport report, {
    MotionSnapshot? motion,
  });
}

/// Deterministic, offline-safe rule engine for environmental advisories.
///
/// Alerts are informational only and must not be treated as safety-critical
/// warnings.
class RuleBasedEnvironmentalAlertService implements EnvironmentalAlertService {
  const RuleBasedEnvironmentalAlertService({
    this.sensoryFriendlyMode = false,
  });

  /// Advisory threshold in °C for heat notice.
  static const double heatAdvisoryC = 35.0;

  /// Warning threshold in °C for extreme heat.
  static const double heatWarningC = 40.0;

  /// Advisory threshold in °C for low temperature.
  static const double coldAdvisoryC = 5.0;

  /// Advisory threshold in km/h for gusty wind.
  static const double highWindAdvisoryKph = 35.0;

  /// Warning threshold in km/h for strong wind.
  static const double highWindWarningKph = 50.0;

  /// Advisory threshold in m/s² for vigorous movement when motion is active.
  static const double vigorousMotionThreshold = 14.5;

  /// When enabled, alert wording uses calmer, lower-urgency phrasing.
  final bool sensoryFriendlyMode;

  @override
  List<EnvironmentalAlert> evaluate(
    WeatherReport report, {
    MotionSnapshot? motion,
  }) {
    final alerts = <EnvironmentalAlert>[];
    final timestamp = report.observedAt;
    final code = report.conditionCode.trim().toLowerCase();

    if (report.isStale) {
      alerts.add(
        EnvironmentalAlert(
          id: 'stale_weather',
          severity: EnvironmentalAlertSeverity.info,
          title: 'Showing cached weather',
          message:
              'Latest weather data could not be refreshed. Displayed conditions may be outdated.',
          timestamp: timestamp,
        ),
      );
    }

    if (report.temperatureC >= heatWarningC) {
      alerts.add(
        EnvironmentalAlert(
          id: 'extreme_heat',
          severity: EnvironmentalAlertSeverity.warning,
          title: sensoryFriendlyMode
              ? 'High heat note'
              : 'Extreme heat warning',
          message:
              'Temperature is ${report.temperatureC.toStringAsFixed(1)} °C. Consider shade, hydration, and limiting outdoor exposure.',
          timestamp: timestamp,
        ),
      );
    } else if (report.temperatureC >= heatAdvisoryC) {
      alerts.add(
        EnvironmentalAlert(
          id: 'heat_advisory',
          severity: EnvironmentalAlertSeverity.advisory,
          title: 'Heat advisory',
          message:
              'Warm conditions (${report.temperatureC.toStringAsFixed(1)} °C). Drink water regularly.',
          timestamp: timestamp,
        ),
      );
    } else if (report.temperatureC <= coldAdvisoryC) {
      alerts.add(
        EnvironmentalAlert(
          id: 'cold_advisory',
          severity: EnvironmentalAlertSeverity.advisory,
          title: 'Cold weather advisory',
          message:
              'Low temperature (${report.temperatureC.toStringAsFixed(1)} °C). Consider wearing warm layers.',
          timestamp: timestamp,
        ),
      );
    }

    if (code.contains('thunder') || code.contains('storm')) {
      alerts.add(
        EnvironmentalAlert(
          id: 'storm_warning',
          severity: EnvironmentalAlertSeverity.warning,
          title: sensoryFriendlyMode
              ? 'Storm conditions note'
              : 'Thunderstorm warning',
          message:
              'Storm activity reported. Consider staying indoors when possible.',
          timestamp: timestamp,
        ),
      );
    } else if (code.contains('heavy_rain') || code.contains('flood')) {
      alerts.add(
        EnvironmentalAlert(
          id: 'heavy_rain_advisory',
          severity: EnvironmentalAlertSeverity.advisory,
          title: 'Heavy rain advisory',
          message:
              'Heavy rain may reduce visibility and make walkways slippery.',
          timestamp: timestamp,
        ),
      );
    }

    final wind = report.windSpeedKph;
    if (wind != null) {
      if (wind >= highWindWarningKph) {
        alerts.add(
          EnvironmentalAlert(
            id: 'strong_wind_warning',
            severity: EnvironmentalAlertSeverity.warning,
            title: sensoryFriendlyMode
                ? 'Strong wind note'
                : 'Strong wind warning',
            message:
                'Wind speed is ${wind.toStringAsFixed(0)} km/h. Secure loose items and take care outdoors.',
            timestamp: timestamp,
          ),
        );
      } else if (wind >= highWindAdvisoryKph) {
        alerts.add(
          EnvironmentalAlert(
            id: 'high_wind_advisory',
            severity: EnvironmentalAlertSeverity.advisory,
            title: 'Gusty wind advisory',
            message:
                'Wind speed is ${wind.toStringAsFixed(0)} km/h. Expect noticeable gusts outdoors.',
            timestamp: timestamp,
          ),
        );
      }
    }

    if (motion != null &&
        motion.isMoving &&
        motion.accelMagnitude >= vigorousMotionThreshold) {
      alerts.add(
        EnvironmentalAlert(
          id: 'motion_activity_info',
          severity: EnvironmentalAlertSeverity.info,
          title: 'Active movement detected',
          message:
              'Device motion suggests brisk movement. Environmental readings remain informational.',
          timestamp: motion.timestamp,
        ),
      );
    }

    // Order highest severity first while preserving deterministic tie order.
    alerts.sort(
      (a, b) => _severityRank(b.severity).compareTo(_severityRank(a.severity)),
    );

    return alerts;
  }

  static int _severityRank(EnvironmentalAlertSeverity severity) {
    return switch (severity) {
      EnvironmentalAlertSeverity.warning => 2,
      EnvironmentalAlertSeverity.advisory => 1,
      EnvironmentalAlertSeverity.info => 0,
    };
  }
}
