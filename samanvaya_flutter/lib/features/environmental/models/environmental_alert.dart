/// Severity levels for informational environmental advisories.
enum EnvironmentalAlertSeverity { info, advisory, warning }

/// Deterministic environmental alert matching the documented
/// `EnvironmentalAlertService` contract.
class EnvironmentalAlert {
  const EnvironmentalAlert({
    required this.id,
    required this.severity,
    required this.title,
    required this.message,
    required this.timestamp,
  });

  /// Stable rule identifier (e.g., `'extreme_heat'`, `'storm_warning'`).
  final String id;

  /// Severity classification (`info`, `advisory`, `warning`).
  final EnvironmentalAlertSeverity severity;

  /// Short alert heading.
  final String title;

  /// Plain-language informational message (not a safety guarantee).
  final String message;

  /// Timestamp when the alert was evaluated.
  final DateTime timestamp;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is EnvironmentalAlert &&
        other.id == id &&
        other.severity == severity &&
        other.title == title &&
        other.message == message &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode => Object.hash(id, severity, title, message, timestamp);
}
