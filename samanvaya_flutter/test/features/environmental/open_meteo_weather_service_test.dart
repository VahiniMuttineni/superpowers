import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:samanvaya/features/environmental/models/location_models.dart';
import 'package:samanvaya/features/environmental/services/open_meteo_weather_service.dart';
import 'package:samanvaya/features/environmental/services/weather_service.dart';

void main() {
  final sampleLocation = LocationSnapshot(
    latitude: 17.3850,
    longitude: 78.4867,
    capturedAt: DateTime.utc(2026, 12, 19, 12, 0),
  );

  String validBody({
    double temp = 29.4,
    int humidity = 62,
    int wmoCode = 2,
    double wind = 14.5,
  }) {
    return jsonEncode(<String, dynamic>{
      'current': <String, dynamic>{
        'time': '2026-12-19T12:00',
        'temperature_2m': temp,
        'relative_humidity_2m': humidity,
        'weather_code': wmoCode,
        'wind_speed_10m': wind,
      },
    });
  }

  group('OpenMeteoWeatherService', () {
    test('parses valid Open-Meteo response and maps WMO codes', () async {
      Uri? capturedUri;
      final client = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          validBody(temp: 31.2, humidity: 70, wmoCode: 95, wind: 42.0),
          200,
        );
      });
      final service = OpenMeteoWeatherService(client: client);

      final report = await service.fetchWeather(sampleLocation);

      expect(capturedUri?.host, 'api.open-meteo.com');
      expect(capturedUri?.queryParameters['latitude'], '17.3850');
      expect(capturedUri?.queryParameters['longitude'], '78.4867');
      expect(report.temperatureC, 31.2);
      expect(report.humidityPercent, 70);
      expect(report.windSpeedKph, 42.0);
      expect(report.conditionCode, 'thunderstorm');
      expect(report.summary, 'Thunderstorm');
      expect(report.isStale, isFalse);
      expect(
        OpenMeteoWeatherService.attributionText,
        contains('Open-Meteo.com (CC BY 4.0)'),
      );
    });

    test(
      'uses default 8-second timeout and falls back to stale cache',
      () async {
        expect(
          OpenMeteoWeatherService.defaultTimeout,
          const Duration(seconds: 8),
        );

        var failNext = false;
        final client = MockClient((_) async {
          if (failNext) {
            await Future<void>.delayed(const Duration(milliseconds: 120));
            return http.Response(validBody(), 200);
          }
          return http.Response(validBody(temp: 26.0, wmoCode: 0), 200);
        });
        final service = OpenMeteoWeatherService(
          client: client,
          timeout: const Duration(milliseconds: 30),
        );

        final fresh = await service.fetchWeather(sampleLocation);
        expect(fresh.isStale, isFalse);
        expect(fresh.conditionCode, 'clear');

        failNext = true;
        final stale = await service.fetchWeather(sampleLocation);
        expect(stale.isStale, isTrue);
        expect(stale.temperatureC, 26.0);
      },
    );

    test(
      'throws WeatherServiceException on network failure without cache',
      () async {
        final client = MockClient((_) async => http.Response('error', 503));
        final service = OpenMeteoWeatherService(client: client);

        await expectLater(
          service.fetchWeather(sampleLocation),
          throwsA(isA<WeatherServiceException>()),
        );
      },
    );

    test(
      'rejects invalid coordinates and malformed/out-of-range payloads',
      () async {
        final client = MockClient(
          (_) async => http.Response(validBody(temp: 999.0), 200),
        );
        final service = OpenMeteoWeatherService(client: client);

        await expectLater(
          service.fetchWeather(
            LocationSnapshot(
              latitude: 120,
              longitude: 0,
              capturedAt: DateTime.utc(2026),
            ),
          ),
          throwsA(isA<WeatherServiceException>()),
        );

        await expectLater(
          service.fetchWeather(sampleLocation),
          throwsA(isA<WeatherServiceException>()),
        );

        final badJsonService = OpenMeteoWeatherService(
          client: MockClient((_) async => http.Response('{}', 200)),
        );
        await expectLater(
          badJsonService.fetchWeather(sampleLocation),
          throwsA(isA<WeatherServiceException>()),
        );
      },
    );
  });
}
