import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../models/motion_snapshot.dart';
import 'motion_sensor_service.dart';

/// Optional foreground-only [MotionSensorService] backed by `sensors_plus`.
///
/// Degrades gracefully to unavailable on web, desktop, and emulators without
/// accelerometer support. Never runs continuous background collection.
class SensorsPlusMotionService implements MotionSensorService {
  SensorsPlusMotionService({
    Stream<AccelerometerEvent> Function()? accelerometerStreamFactory,
    bool Function()? platformSupported,
    this.movementDeltaThreshold = 1.2,
    DateTime Function()? clock,
  }) : _streamFactory =
           accelerometerStreamFactory ?? (() => accelerometerEventStream()),
       _platformSupported = platformSupported ?? _defaultPlatformSupported,
       _clock = clock ?? DateTime.now;

  /// Approximate Earth gravity magnitude in m/s².
  static const double standardGravity = 9.81;

  final Stream<AccelerometerEvent> Function() _streamFactory;
  final bool Function() _platformSupported;

  /// Deviation from gravity (m/s²) required to classify the device as moving.
  final double movementDeltaThreshold;
  final DateTime Function() _clock;

  static bool _defaultPlatformSupported() {
    if (kIsWeb) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  Future<bool> isAvailable() async {
    if (!_platformSupported()) {
      return false;
    }
    try {
      await _streamFactory().first.timeout(const Duration(seconds: 2));
      return true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on TimeoutException {
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<MotionSnapshot> watchMotion() {
    if (!_platformSupported()) {
      return const Stream<MotionSnapshot>.empty();
    }

    return _streamFactory().map((event) {
      final magnitude = math.sqrt(
        event.x * event.x + event.y * event.y + event.z * event.z,
      );
      final isMoving =
          (magnitude - standardGravity).abs() >= movementDeltaThreshold;

      return MotionSnapshot(
        accelMagnitude: magnitude,
        isMoving: isMoving,
        timestamp: _clock().toUtc(),
      );
    });
  }
}
