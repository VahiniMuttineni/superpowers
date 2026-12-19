/// Ephemeral motion sensor reading matching the optional
/// `MotionSensorService` contract.
class MotionSnapshot {
  const MotionSnapshot({
    required this.accelMagnitude,
    required this.isMoving,
    required this.timestamp,
  });

  /// Acceleration vector magnitude in m/s² (gravity at rest is ~9.81 m/s²).
  final double accelMagnitude;

  /// Whether motion exceeds the movement threshold.
  final bool isMoving;

  /// Timestamp when the sample was recorded.
  final DateTime timestamp;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MotionSnapshot &&
        other.accelMagnitude == accelMagnitude &&
        other.isMoving == isMoving &&
        other.timestamp == timestamp;
  }

  @override
  int get hashCode => Object.hash(accelMagnitude, isMoving, timestamp);
}
