/// Weather snapshot matching the documented `WeatherService` contract.
class WeatherReport {
  const WeatherReport({
    required this.temperatureC,
    required this.conditionCode,
    required this.summary,
    this.humidityPercent,
    this.windSpeedKph,
    required this.observedAt,
    required this.isStale,
  });

  /// Air temperature in degrees Celsius.
  final double temperatureC;

  /// Provider-independent condition code (e.g., `'clear'`, `'rain'`, `'storm'`).
  final String conditionCode;

  /// Human-readable short weather summary.
  final String summary;

  /// Optional relative humidity percentage (`0` to `100`).
  final int? humidityPercent;

  /// Optional wind speed in kilometers per hour.
  final double? windSpeedKph;

  /// Timestamp when the weather reading was observed.
  final DateTime observedAt;

  /// True when serving a short-lived fallback report after a failed refresh.
  final bool isStale;

  /// Validates that numeric weather values are finite and within sensible bounds.
  bool get hasValidRanges {
    if (!temperatureC.isFinite || temperatureC < -100 || temperatureC > 70) {
      return false;
    }
    final humidity = humidityPercent;
    if (humidity != null && (humidity < 0 || humidity > 100)) {
      return false;
    }
    final wind = windSpeedKph;
    if (wind != null && (!wind.isFinite || wind < 0 || wind > 400)) {
      return false;
    }
    return true;
  }

  /// Returns a copy with [isStale] overridden (e.g., when falling back offline).
  WeatherReport copyWith({bool? isStale}) {
    return WeatherReport(
      temperatureC: temperatureC,
      conditionCode: conditionCode,
      summary: summary,
      humidityPercent: humidityPercent,
      windSpeedKph: windSpeedKph,
      observedAt: observedAt,
      isStale: isStale ?? this.isStale,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is WeatherReport &&
        other.temperatureC == temperatureC &&
        other.conditionCode == conditionCode &&
        other.summary == summary &&
        other.humidityPercent == humidityPercent &&
        other.windSpeedKph == windSpeedKph &&
        other.observedAt == observedAt &&
        other.isStale == isStale;
  }

  @override
  int get hashCode => Object.hash(
    temperatureC,
    conditionCode,
    summary,
    humidityPercent,
    windSpeedKph,
    observedAt,
    isStale,
  );
}
