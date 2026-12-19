import 'dart:async';

import '../models/motion_snapshot.dart';

/// Optional local Dart interface for device motion sensors (Member 4 contract).
///
/// Must degrade cleanly to unavailable on web and devices without sensors.
abstract interface class MotionSensorService {
  Future<bool> isAvailable();
  Stream<MotionSnapshot> watchMotion();
}

/// Configurable mock implementation of [MotionSensorService].
class MockMotionSensorService implements MotionSensorService {
  MockMotionSensorService({
    this.available = true,
    this.isMoving = false,
    this.accelMagnitude = 9.81,
    this.shouldThrowOnStream = false,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Whether motion hardware is simulated as available.
  bool available;

  /// Whether the mock device is simulated as moving.
  bool isMoving;

  /// Simulated acceleration magnitude in m/s².
  double accelMagnitude;

  /// When true, `watchMotion()` emits an error event.
  bool shouldThrowOnStream;

  final DateTime Function() _clock;
  final StreamController<MotionSnapshot> _controller =
      StreamController<MotionSnapshot>.broadcast();

  /// Emits an immediate snapshot reflecting the current mock properties.
  void emitSample({double? magnitude, bool? moving}) {
    if (magnitude != null) {
      accelMagnitude = magnitude;
    }
    if (moving != null) {
      isMoving = moving;
    }
    if (!_controller.isClosed) {
      _controller.add(
        MotionSnapshot(
          accelMagnitude: accelMagnitude,
          isMoving: isMoving,
          timestamp: _clock().toUtc(),
        ),
      );
    }
  }

  /// Releases the internal stream controller when no longer needed.
  Future<void> dispose() => _controller.close();

  @override
  Future<bool> isAvailable() async => available;

  @override
  Stream<MotionSnapshot> watchMotion() {
    if (shouldThrowOnStream) {
      return Stream<MotionSnapshot>.error(
        const MotionSensorException('Mock motion sensor failed to start.'),
      );
    }
    if (!available) {
      return const Stream<MotionSnapshot>.empty();
    }

    return Stream<MotionSnapshot>.multi((multi) {
      multi.add(
        MotionSnapshot(
          accelMagnitude: accelMagnitude,
          isMoving: isMoving,
          timestamp: _clock().toUtc(),
        ),
      );
      final subscription = _controller.stream.listen(
        multi.add,
        onError: multi.addError,
        onDone: multi.close,
      );
      multi.onCancel = subscription.cancel;
    });
  }
}

/// Recoverable failure raised by a [MotionSensorService] implementation.
class MotionSensorException implements Exception {
  const MotionSensorException(this.message);

  final String message;

  @override
  String toString() => 'MotionSensorException: $message';
}
