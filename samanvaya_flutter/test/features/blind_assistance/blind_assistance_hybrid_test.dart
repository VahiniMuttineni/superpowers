import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/blind_assistance/blind_assistance.dart';

/// Fake live (non-simulated) camera used strictly in unit/widget tests.
class _FakeLiveCameraService implements CameraService {
  final ValueNotifier<CameraStatus> _status = ValueNotifier(CameraStatus.ready);
  final StreamController<CameraFrame> _frames = StreamController.broadcast();

  @override
  ValueListenable<CameraStatus> get status => _status;

  @override
  bool get isSimulated => false;

  @override
  Future<void> initialize() async => _status.value = CameraStatus.ready;

  @override
  Stream<CameraFrame> get frameStream => _frames.stream;

  @override
  Future<CameraFrame> captureSnapshot() async => CameraFrame(
    bytes: Uint8List(0),
    width: 640,
    height: 480,
    timestamp: DateTime(2026),
    isSimulated: false,
    sceneLabel: 'Test live camera frame',
  );

  @override
  Future<void> dispose() async {
    await _frames.close();
    _status.dispose();
  }
}

/// Fake live (non-simulated) TTS used strictly in unit/widget tests.
class _FakeLiveAnnouncementService implements AnnouncementService {
  final List<String> spoken = [];

  @override
  bool get isSimulated => false;

  @override
  Future<void> speak(
    String text, {
    bool interrupt = false,
    String? locale,
  }) async {
    spoken.add(text);
  }

  @override
  Future<void> stop() async {}
}

void main() {
  testWidgets(
    'hybrid mode clearly distinguishes live camera/audio from simulated ML',
    (tester) async {
      final liveCamera = _FakeLiveCameraService();
      final liveTts = _FakeLiveAnnouncementService();
      final controller = BlindAssistanceController(
        cameraService: liveCamera,
        objectDetectionService: MockObjectDetectionService(),
        ocrService: MockOcrService(),
        announcementService: liveTts,
        hapticFeedbackService: MockHapticFeedbackService(),
        proximityAlertFeedbackService: DefaultProximityAlertFeedbackService(
          announcementService: liveTts,
          hapticFeedbackService: MockHapticFeedbackService(),
        ),
        ownsServices: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BlindAssistanceScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.state.isHybridMode, isTrue);
      expect(controller.state.isCameraSimulated, isFalse);
      expect(controller.state.isAudioSimulated, isFalse);
      expect(controller.state.isDetectionSimulated, isTrue);
      expect(controller.state.isOcrSimulated, isTrue);

      expect(find.textContaining('HYBRID MODE'), findsOneWidget);
      expect(find.textContaining('Live camera'), findsOneWidget);
      expect(find.textContaining('LIVE CAMERA'), findsOneWidget);
      expect(find.text('SIMULATED'), findsOneWidget);
      // Spoken alert still clearly prefixes "Demo:" for simulated detections!
      expect(liveTts.spoken.first, startsWith('Demo: '));

      controller.dispose();
    },
  );
}
