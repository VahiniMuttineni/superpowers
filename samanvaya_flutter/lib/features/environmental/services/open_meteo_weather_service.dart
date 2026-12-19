import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/location_models.dart';
import '../models/weather_models.dart';
import 'weather_service.dart';

/// Weather adapter using the free, non-commercial Open-Meteo HTTPS API
/// (no API key required; CC BY 4.0 attribution must be displayed in the UI).
class OpenMeteoWeatherService implements WeatherService {
  OpenMeteoWeatherService({
    http.Client? client,
    this.timeout = defaultTimeout,
    DateTime Function()? clock,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _clock = clock ?? DateTime.now;

  /// Required network timeout per Batch 4C specification.
  static const Duration defaultTimeout = Duration(seconds: 8);

  /// Visible attribution required by Open-Meteo's CC BY 4.0 license.
  static const String attributionText =
      'Weather data by Open-Meteo.com (CC BY 4.0)';

  /// Source link for Open-Meteo documentation/attribution.
  static const String attributionUrl = 'https://open-meteo.com/';

  /// License link for CC BY 4.0.
  static const String licenseUrl =
      'https://creativecommons.org/licenses/by/4.0/';

  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;
  final DateTime Function() _clock;

  WeatherReport? _lastFreshReport;

  /// Builds the Open-Meteo current-weather HTTPS URI for [location].
  static Uri buildUri(LocationSnapshot location) {
    return Uri.https('api.open-meteo.com', '/v1/forecast', <String, String>{
      'latitude': location.latitude.toStringAsFixed(4),
      'longitude': location.longitude.toStringAsFixed(4),
      'current':
          'temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m',
      'wind_speed_unit': 'kmh',
      'timezone': 'UTC',
    });
  }

  @override
  Future<WeatherReport> fetchWeather(LocationSnapshot location) async {
    if (!location.hasValidCoordinates) {
      throw const WeatherServiceException(
        'Invalid location coordinates provided.',
      );
    }

    final uri = buildUri(location);

    try {
      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode != 200) {
        return _fallbackOrThrow(
          'Weather service returned an error (HTTP ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return _fallbackOrThrow('Weather response format was invalid.');
      }

      final current = decoded['current'];
      if (current is! Map<String, dynamic>) {
        return _fallbackOrThrow('Current weather data was unavailable.');
      }

      final rawTemp = current['temperature_2m'];
      final rawCode = current['weather_code'];
      if (rawTemp is! num || rawCode is! num) {
        return _fallbackOrThrow('Weather values were missing or invalid.');
      }

      final rawHumidity = current['relative_humidity_2m'];
      final rawWind = current['wind_speed_10m'];
      final rawTime = current['time'];

      final (String conditionCode, String summary) = mapWmoWeatherCode(
        rawCode.toInt(),
      );

      DateTime observedAt;
      if (rawTime is String && rawTime.isNotEmpty) {
        final parsed = DateTime.tryParse(
          rawTime.endsWith('Z') ? rawTime : '${rawTime}Z',
        );
        observedAt = parsed?.toUtc() ?? _clock().toUtc();
      } else {
        observedAt = _clock().toUtc();
      }

      final report = WeatherReport(
        temperatureC: rawTemp.toDouble(),
        conditionCode: conditionCode,
        summary: summary,
        humidityPercent: rawHumidity is num ? rawHumidity.round() : null,
        windSpeedKph: rawWind is num ? rawWind.toDouble() : null,
        observedAt: observedAt,
        isStale: false,
      );

      if (!report.hasValidRanges) {
        return _fallbackOrThrow('Weather values were outside expected bounds.');
      }

      _lastFreshReport = report;
      return report;
    } on TimeoutException {
      return _fallbackOrThrow(
        'Weather request timed out after ${timeout.inSeconds} seconds.',
      );
    } on WeatherServiceException {
      rethrow;
    } catch (_) {
      return _fallbackOrThrow(
        'Unable to reach Open-Meteo. Check your internet connection and retry.',
      );
    }
  }

  WeatherReport _fallbackOrThrow(String message) {
    final cached = _lastFreshReport;
    if (cached != null) {
      return cached.copyWith(isStale: true);
    }
    throw WeatherServiceException(message);
  }

  /// Maps WMO weather interpretation codes to Samanvaya condition codes and
  /// plain-language summaries.
  static (String conditionCode, String summary) mapWmoWeatherCode(int wmoCode) {
    return switch (wmoCode) {
      0 => ('clear', 'Clear sky'),
      1 => ('clear', 'Mainly clear'),
      2 => ('partly_cloudy', 'Partly cloudy'),
      3 => ('cloudy', 'Overcast'),
      45 || 48 => ('fog', 'Foggy'),
      51 || 53 || 55 => ('drizzle', 'Light drizzle'),
      56 || 57 => ('freezing_drizzle', 'Freezing drizzle'),
      61 || 63 => ('rain', 'Rain showers'),
      65 => ('heavy_rain', 'Heavy rain'),
      66 || 67 => ('freezing_rain', 'Freezing rain'),
      71 || 73 || 75 || 77 => ('snow', 'Snow'),
      80 || 81 => ('rain', 'Rain showers'),
      82 => ('heavy_rain', 'Heavy rain showers'),
      85 || 86 => ('snow', 'Snow showers'),
      95 || 96 || 99 => ('thunderstorm', 'Thunderstorm'),
      _ => ('unknown', 'Current conditions'),
    };
  }

  /// Releases the owned HTTP client when created without injection.
  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
