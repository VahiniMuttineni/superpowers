import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/environmental/services/sensors_plus_motion_service.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  group('SensorsPlusMotionService', () {
    test(
      'returns unavailable when platform is unsupported or missing plugin',
      () async {
        final unsupported = SensorsPlusMotionService(
          platformSupported: () => false,
        );
        expect(await unsupported.isAvailable(), isFalse);
        expect(await unsupported.watchMotion().isEmpty, isTrue);

        final missingPlugin = SensorsPlusMotionService(
          platformSupported: () => true,
          accelerometerStreamFactory: () => Stream<AccelerometerEvent>.error(
            MissingPluginException('missing'),
          ),
        );
        expect(await missingPlugin.isAvailable(), isFalse);
      },
    );

    test(
      'maps accelerometer events into MotionSnapshot with moving flag',
      () async {
        final now = DateTime.utc(2026, 12, 19, 12, 0);
        final service = SensorsPlusMotionService(
          platformSupported: () => true,
          clock: () => now,
          accelerometerStreamFactory: () =>
              Stream<AccelerometerEvent>.fromIterable(
                <AccelerometerEvent>[
                  AccelerometerEvent(0, 9.81, 0, now),
                  AccelerometerEvent(0, 15.0, 0, now),
                ],
              ),
        );

        expect(await service.isAvailable(), isTrue);
        final samples = await service.watchMotion().toList();
        expect(samples.length, 2);
        expect(samples[0].isMoving, isFalse);
        expect(samples[0].accelMagnitude, closeTo(9.81, 0.01));
        expect(samples[1].isMoving, isTrue);
        expect(samples[1].accelMagnitude, closeTo(15.0, 0.01));
      },
    );
  });
}
