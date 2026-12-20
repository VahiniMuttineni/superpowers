import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/mock_preferences_service.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/features/blind_assistance/blind_assistance.dart';

class _LiveStreamOnlyCamera implements CameraService {
  final ValueNotifier<CameraStatus> _status = ValueNotifier(CameraStatus.ready);
  final StreamController<CameraFrame> _frames = StreamController.broadcast();
  int snapshotCalls = 0;

  void emitRgbFrame() {
    _frames.add(
      CameraFrame(
        bytes: Uint8List(300 * 300 * 3),
        width: 300,
        height: 300,
        timestamp: DateTime(2026),
        isSimulated: false,
      ),
    );
  }

  @override
  ValueListenable<CameraStatus> get status => _status;

  @override
  bool get isSimulated => false;

  @override
  Future<void> initialize() async => _status.value = CameraStatus.ready;

  @override
  Stream<CameraFrame> get frameStream => _frames.stream;

  @override
  Future<CameraFrame> captureSnapshot() async {
    snapshotCalls++;
    throw UnsupportedError('JPEG snapshot should not run in live detect mode.');
  }

  @override
  Future<void> dispose() async {
    await _frames.close();
    _status.dispose();
  }
}

class _FakeHardwareCamera extends NativeCameraService {
  int initCalls = 0;
  int pauseCalls = 0;
  final ValueNotifier<CameraStatus> _fakeStatus = ValueNotifier(
    CameraStatus.uninitialized,
  );

  @override
  ValueListenable<CameraStatus> get status => _fakeStatus;

  @override
  Future<void> initialize() async {
    initCalls++;
    _fakeStatus.value = CameraStatus.ready;
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    setScanningActive(false);
    _fakeStatus.value = CameraStatus.uninitialized;
  }

  @override
  Future<void> dispose() async {
    setScanningActive(false);
    _fakeStatus.dispose();
  }
}

class _LiveCountingDetector implements ObjectDetectionService {
  int analyzeCalls = 0;

  @override
  bool get isSimulated => false;

  @override
  Future<void> initialize() async {}

  @override
  Future<DetectionResult> analyzeFrame(CameraFrame frame) async {
    analyzeCalls++;
    return DetectionResult(
      items: const [
        DetectedItem(
          label: 'Person',
          category: DetectedCategory.person,
          confidence: 0.9,
          relativePosition: RelativePosition.center,
          proximityHint: ProximityLevel.near,
          isSimulated: false,
        ),
      ],
      timestamp: DateTime(2026),
      isSimulated: false,
    );
  }

  @override
  Future<void> dispose() async {}
}

void main() {
  group('DetectionPostProcessor', () {
    test('filters below threshold and sorts near obstacles/people first', () {
      const items = [
        DetectedItem(
          label: 'Far Bag',
          category: DetectedCategory.object,
          confidence: 0.80,
          relativePosition: RelativePosition.right,
          proximityHint: ProximityLevel.far,
        ),
        DetectedItem(
          label: 'Noise',
          category: DetectedCategory.object,
          confidence: 0.30,
          relativePosition: RelativePosition.left,
          proximityHint: ProximityLevel.near,
        ),
        DetectedItem(
          label: 'Person',
          category: DetectedCategory.person,
          confidence: 0.92,
          relativePosition: RelativePosition.center,
          proximityHint: ProximityLevel.near,
        ),
        DetectedItem(
          label: 'Chair',
          category: DetectedCategory.obstacle,
          confidence: 0.70,
          relativePosition: RelativePosition.left,
          proximityHint: ProximityLevel.near,
        ),
      ];

      final result = DetectionPostProcessor.filterAndSort(items);
      expect(result.map((e) => e.label).toList(), [
        'Chair',
        'Person',
        'Far Bag',
      ]);
    });

    test('computes left/center/right and approximate proximity buckets', () {
      expect(
        DetectionPostProcessor.positionFromNormalizedCenterX(0.2),
        RelativePosition.left,
      );
      expect(
        DetectionPostProcessor.positionFromNormalizedCenterX(0.5),
        RelativePosition.center,
      );
      expect(
        DetectionPostProcessor.positionFromNormalizedCenterX(0.8),
        RelativePosition.right,
      );
      expect(
        DetectionPostProcessor.proximityFromAreaRatio(0.30),
        ProximityLevel.near,
      );
      expect(
        DetectionPostProcessor.proximityFromAreaRatio(0.12),
        ProximityLevel.medium,
      );
      expect(
        DetectionPostProcessor.proximityFromAreaRatio(0.03),
        ProximityLevel.far,
      );
      expect(
        DetectionPostProcessor.proximityFromAreaRatio(0.0),
        ProximityLevel.unknown,
      );
    });
  });

  group('normalizeOcrResult', () {
    test('trims whitespace and drops empty blocks', () {
      final result = normalizeOcrResult(
        rawBlocks: const [
          OcrBlock(text: '  EXIT  ', confidence: 0.95),
          OcrBlock(text: '   ', confidence: 0.2),
          OcrBlock(text: 'Stairs ahead\n', confidence: 0.88),
        ],
        timestamp: DateTime(2026),
        isSimulated: true,
      );

      expect(result.fullText, 'EXIT\nStairs ahead');
      expect(result.blocks.length, 2);
      expect(result.isEmpty, isFalse);
      expect(result.isSimulated, isTrue);
    });
  });

  group('DefaultProximityAlertFeedbackService', () {
    test(
      'throttles repeated non-urgent alerts within cooldown window',
      () async {
        var now = DateTime(2026, 1, 1, 10, 0, 0);
        final tts = MockAnnouncementService();
        final haptics = MockHapticFeedbackService();
        final prefs = MockPreferencesService();
        await prefs.load();

        final service = DefaultProximityAlertFeedbackService(
          announcementService: tts,
          hapticFeedbackService: haptics,
          preferencesService: prefs,
          standardCooldown: const Duration(seconds: 4),
          clock: () => now,
        );

        const item = DetectedItem(
          label: 'Chair',
          category: DetectedCategory.obstacle,
          confidence: 0.8,
          relativePosition: RelativePosition.left,
          proximityHint: ProximityLevel.medium,
          isSimulated: true,
        );

        final first = await service.notify(item);
        final second = await service.notify(item);
        now = now.add(const Duration(seconds: 5));
        final third = await service.notify(item);

        expect(first, isNotNull);
        expect(second, isNull);
        expect(third, isNotNull);
        expect(tts.spokenQueue.length, 2);
        expect(haptics.triggeredPatterns, [
          HapticPattern.warning,
          HapticPattern.warning,
        ]);

        tts.dispose();
        prefs.dispose();
      },
    );

    test(
      'honors muted audio, haptic, visual toggles and sensory-friendly mode',
      () async {
        final tts = MockAnnouncementService();
        final haptics = MockHapticFeedbackService();
        final prefs = MockPreferencesService();
        await prefs.load();
        await prefs.update(
          const UserPreferencesDraft(
            audioAlertsEnabled: false,
            hapticAlertsEnabled: true,
            visualAlertsEnabled: false,
            sensoryFriendlyMode: true,
          ),
        );

        final service = DefaultProximityAlertFeedbackService(
          announcementService: tts,
          hapticFeedbackService: haptics,
          preferencesService: prefs,
        );

        const item = DetectedItem(
          label: 'Person',
          category: DetectedCategory.person,
          confidence: 0.9,
          relativePosition: RelativePosition.center,
          proximityHint: ProximityLevel.near,
        );

        final banner = await service.notify(item);
        expect(banner, isNull);
        expect(tts.spokenQueue, isEmpty);
        // Sensory-friendly downgrades urgent haptic to gentler warning pattern.
        expect(haptics.triggeredPatterns, [HapticPattern.warning]);

        tts.dispose();
        prefs.dispose();
      },
    );
  });

  group('BlindAssistanceController', () {
    test('initializes in demo mode, runs detection and OCR cleanly', () async {
      final camera = MockCameraService(simulatedDelay: Duration.zero);
      final detector = MockObjectDetectionService();
      final ocr = MockOcrService();
      final tts = MockAnnouncementService();
      final haptics = MockHapticFeedbackService();
      final prefs = MockPreferencesService();
      await prefs.load();

      final controller = BlindAssistanceController(
        cameraService: camera,
        objectDetectionService: detector,
        ocrService: ocr,
        announcementService: tts,
        hapticFeedbackService: haptics,
        proximityAlertFeedbackService: DefaultProximityAlertFeedbackService(
          announcementService: tts,
          hapticFeedbackService: haptics,
          preferencesService: prefs,
        ),
        preferencesService: prefs,
      );

      await controller.initialize();
      expect(controller.state.loadState, FeatureLoadState.success);
      expect(controller.state.isDemoMode, isTrue);
      expect(controller.state.latestDetection, isNotNull);
      expect(controller.state.latestDetection!.isSimulated, isTrue);
      expect(controller.state.latestDetection!.items, isNotEmpty);

      await controller.captureAndReadText();
      expect(controller.state.mode, BlindAssistanceMode.readText);
      expect(controller.state.latestOcr, isNotNull);
      expect(controller.state.latestOcr!.fullText, contains('EXIT'));
      expect(tts.spokenQueue.last, contains('Demo text:'));

      controller.dispose();
      await camera.dispose();
      tts.dispose();
      prefs.dispose();
    });

    test('surfaces camera permissionDenied and unavailable honestly', () async {
      final deniedCamera = MockCameraService(
        initialStatus: CameraStatus.permissionDenied,
        simulatedDelay: Duration.zero,
      );
      final tts = MockAnnouncementService();
      final controller = BlindAssistanceController(
        cameraService: deniedCamera,
        objectDetectionService: MockObjectDetectionService(),
        ocrService: MockOcrService(),
        announcementService: tts,
        hapticFeedbackService: MockHapticFeedbackService(),
        proximityAlertFeedbackService: MockProximityAlertFeedbackService(),
      );

      await controller.initialize();
      expect(controller.state.loadState, FeatureLoadState.error);
      expect(controller.state.errorMessage, contains('permission'));

      controller.dispose();
      await deniedCamera.dispose();
      tts.dispose();

      final unavailableCamera = UnavailableCameraService();
      final unavailableController = BlindAssistanceController(
        cameraService: unavailableCamera,
        objectDetectionService: UnavailableObjectDetectionService(),
        ocrService: UnavailableOcrService(),
        announcementService: UnavailableAnnouncementService(),
        hapticFeedbackService: MockHapticFeedbackService(),
        proximityAlertFeedbackService: MockProximityAlertFeedbackService(),
      );

      await unavailableController.initialize();
      expect(
        unavailableController.state.loadState,
        FeatureLoadState.unavailable,
      );

      unavailableController.dispose();
      await unavailableCamera.dispose();
    });

    test(
      'native detect mode skips JPEG auto-snapshot and runs live stream frames',
      () async {
        final camera = _LiveStreamOnlyCamera();
        final detector = _LiveCountingDetector();
        final controller = BlindAssistanceController(
          cameraService: camera,
          objectDetectionService: detector,
          ocrService: MockOcrService(),
          announcementService: MockAnnouncementService(),
          hapticFeedbackService: MockHapticFeedbackService(),
          proximityAlertFeedbackService: MockProximityAlertFeedbackService(),
          minAnalysisInterval: Duration.zero,
        );

        await controller.initialize();
        expect(controller.state.loadState, FeatureLoadState.success);
        expect(camera.snapshotCalls, 0);
        expect(detector.analyzeCalls, 0);

        controller.toggleContinuousScan();
        expect(controller.state.isScanning, isTrue);
        expect(camera.snapshotCalls, 0);

        camera.emitRgbFrame();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(detector.analyzeCalls, 1);
        expect(controller.state.latestDetection!.items.first.label, 'Person');
        expect(controller.state.latestDetection!.isSimulated, isFalse);

        controller.dispose();
        await camera.dispose();
      },
    );

    test(
      'pausing live scan or camera releases hardware and stops snapshot polling until resumed',
      () async {
        final camera = _FakeHardwareCamera();
        final controller = BlindAssistanceController(
          cameraService: camera,
          objectDetectionService: _LiveCountingDetector(),
          ocrService: MockOcrService(),
          announcementService: MockAnnouncementService(),
          hapticFeedbackService: MockHapticFeedbackService(),
          proximityAlertFeedbackService: MockProximityAlertFeedbackService(),
        );

        await controller.initialize();
        expect(camera.initCalls, 1);
        expect(camera.status.value, CameraStatus.ready);
        expect(camera.isScanActive, isFalse);

        // Start Live Scan enables scanning flag.
        controller.toggleContinuousScan();
        expect(controller.state.isScanning, isTrue);
        expect(camera.isScanActive, isTrue);

        // Pausing Live Scan disables polling AND releases the hardware camera.
        controller.toggleContinuousScan();
        await Future<void>.delayed(Duration.zero);
        expect(controller.state.isScanning, isFalse);
        expect(camera.isScanActive, isFalse);
        expect(camera.pauseCalls, 1);
        expect(camera.status.value, CameraStatus.uninitialized);
        expect(controller.state.cameraStatus, CameraStatus.uninitialized);
        expect(controller.isCameraLive, isFalse);

        // Resuming Live Scan re-initializes the hardware camera cleanly.
        controller.toggleContinuousScan();
        await Future<void>.delayed(Duration.zero);
        expect(camera.initCalls, 2);
        expect(camera.status.value, CameraStatus.ready);
        expect(controller.state.isScanning, isTrue);
        expect(camera.isScanActive, isTrue);

        // Explicit Turn Off Camera releases hardware again.
        await controller.pauseCamera();
        expect(camera.pauseCalls, 2);
        expect(controller.state.isScanning, isFalse);
        expect(camera.status.value, CameraStatus.uninitialized);
        expect(controller.state.statusMessage, contains('hardware turned off'));

        controller.dispose();
        await camera.dispose();
      },
    );
  });
}
