import '../models/location_models.dart';
import '../models/weather_models.dart';

/// Weather adapter contract (Member 4 contract).
///
/// External HTTP providers (e.g., Open-Meteo) will implement this interface in
/// a later phase. No real network calls or API keys belong in mocks.
abstract interface class WeatherService {
  Future<WeatherReport> fetchWeather(LocationSnapshot location);
}

/// Predefined mock weather states for hackathon demos and tests.
enum MockWeatherScenario {
  pleasant,
  extremeHeat,
  heavyRain,
  thunderstorm,
  coldSnap,
  staleCache,
  networkError,
}

/// In-memory mock implementation of [WeatherService].
class MockWeatherService implements WeatherService {
  MockWeatherService({
    this.scenario = MockWeatherScenario.pleasant,
    this.delay = Duration.zero,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Active mock weather scenario.
  MockWeatherScenario scenario;

  /// Optional artificial latency for previewing `loading` state.
  Duration delay;

  final DateTime Function() _clock;
  WeatherReport? _lastReport;

  @override
  Future<WeatherReport> fetchWeather(LocationSnapshot location) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    if (!location.hasValidCoordinates) {
      throw const WeatherServiceException(
        'Invalid location coordinates provided.',
      );
    }

    final now = _clock().toUtc();

    switch (scenario) {
      case MockWeatherScenario.networkError:
        throw const WeatherServiceException(
          'Weather service timed out. Check your connection and retry.',
        );
      case MockWeatherScenario.staleCache:
        final base =
            _lastReport ?? _buildReport(MockWeatherScenario.pleasant, now);
        final stale = base.copyWith(isStale: true);
        _lastReport = stale;
        return stale;
      case MockWeatherScenario.pleasant:
      case MockWeatherScenario.extremeHeat:
      case MockWeatherScenario.heavyRain:
      case MockWeatherScenario.thunderstorm:
      case MockWeatherScenario.coldSnap:
        final report = _buildReport(scenario, now);
        _lastReport = report;
        return report;
    }
  }

  WeatherReport _buildReport(MockWeatherScenario active, DateTime now) {
    return switch (active) {
      MockWeatherScenario.extremeHeat => WeatherReport(
        temperatureC: 41.5,
        conditionCode: 'clear_hot',
        summary: 'Very hot and sunny',
        humidityPercent: 24,
        windSpeedKph: 14.0,
        observedAt: now,
        isStale: false,
      ),
      MockWeatherScenario.heavyRain => WeatherReport(
        temperatureC: 23.0,
        conditionCode: 'heavy_rain',
        summary: 'Heavy rain showers',
        humidityPercent: 92,
        windSpeedKph: 34.0,
        observedAt: now,
        isStale: false,
      ),
      MockWeatherScenario.thunderstorm => WeatherReport(
        temperatureC: 21.5,
        conditionCode: 'thunderstorm',
        summary: 'Thunderstorm with gusty winds',
        humidityPercent: 95,
        windSpeedKph: 58.0,
        observedAt: now,
        isStale: false,
      ),
      MockWeatherScenario.coldSnap => WeatherReport(
        temperatureC: 2.0,
        conditionCode: 'cold_wind',
        summary: 'Cold and breezy',
        humidityPercent: 60,
        windSpeedKph: 28.0,
        observedAt: now,
        isStale: false,
      ),
      MockWeatherScenario.pleasant ||
      MockWeatherScenario.staleCache ||
      MockWeatherScenario.networkError => WeatherReport(
        temperatureC: 25.0,
        conditionCode: 'partly_cloudy',
        summary: 'Partly cloudy and mild',
        humidityPercent: 54,
        windSpeedKph: 11.0,
        observedAt: now,
        isStale: false,
      ),
    };
  }
}

/// Recoverable failure raised by a [WeatherService] implementation.
class WeatherServiceException implements Exception {
  const WeatherServiceException(this.message);

  final String message;

  @override
  String toString() => 'WeatherServiceException: $message';
}
