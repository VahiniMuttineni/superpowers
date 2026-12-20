import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';

import '../models/blind_assistance_models.dart';
import '../services/announcement_service.dart';
import '../services/camera_service.dart';
import '../services/coordinated_announcement_service.dart';
import '../services/haptic_feedback_service.dart';
import '../services/native_announcement_service.dart';
import '../services/native_camera_service.dart';
import '../services/native_object_detection_service.dart';
import '../services/native_ocr_service.dart';
import '../services/object_detection_service.dart';
import '../services/ocr_service.dart';
import '../services/proximity_alert_feedback_service.dart';

/// Feature controller connecting camera, object detection, OCR, TTS, haptics,
/// and Member 1's shared [PreferencesService] to `BlindAssistanceScreen`.
class BlindAssistanceController extends ChangeNotifier {
  BlindAssistanceController({
    required this.cameraService,
    required this.objectDetectionService,
    required this.ocrService,
    required this.announcementService,
    required this.hapticFeedbackService,
    required this.proximityAlertFeedbackService,
    this.preferencesService,
    this.ownsServices = false,
    this.minAnalysisInterval = const Duration(milliseconds: 900),
  });

  /// Creates a ready-to-run demo controller using clearly labeled mocks and
  /// built-in Flutter haptic feedback (no external plugins required).
  ///
  /// When [speechCoordinator] is provided, all speech routes through the shared
  /// coordinator under [SpeechOwner.blindAssistance] instead of creating a
  /// separate announcement engine.
  factory BlindAssistanceController.mock({
    PreferencesService? preferencesService,
    SpeechCoordinator? speechCoordinator,
  }) {
    final AnnouncementService announcements = speechCoordinator != null
        ? CoordinatedAnnouncementService(coordinator: speechCoordinator)
        : MockAnnouncementService();
    const haptics = FlutterHapticFeedbackService();
    return BlindAssistanceController(
      cameraService: MockCameraService(),
      objectDetectionService: MockObjectDetectionService(),
      ocrService: MockOcrService(),
      announcementService: announcements,
      hapticFeedbackService: haptics,
      proximityAlertFeedbackService: DefaultProximityAlertFeedbackService(
        announcementService: announcements,
        hapticFeedbackService: haptics,
        preferencesService: preferencesService,
      ),
      preferencesService: preferencesService,
      ownsServices: true,
    );
  }

  /// Creates a native Android/iOS controller wiring real camera, ML Kit OCR,
  /// TFLite object detection, built-in Flutter haptics, and (when provided)
  /// Samanvaya's shared [speechCoordinator] — **zero** duplicate `FlutterTts`
  /// instances in integrated builds.
  factory BlindAssistanceController.native({
    PreferencesService? preferencesService,
    SpeechCoordinator? speechCoordinator,
  }) {
    final camera = NativeCameraService();
    final AnnouncementService announcements = speechCoordinator != null
        ? CoordinatedAnnouncementService(coordinator: speechCoordinator)
        : NativeAnnouncementService();
    const haptics = FlutterHapticFeedbackService();
    return BlindAssistanceController(
      cameraService: camera,
      objectDetectionService: NativeObjectDetectionService(),
      ocrService: NativeOcrService(),
      announcementService: announcements,
      hapticFeedbackService: haptics,
      proximityAlertFeedbackService: DefaultProximityAlertFeedbackService(
        announcementService: announcements,
        hapticFeedbackService: haptics,
        preferencesService: preferencesService,
      ),
      preferencesService: preferencesService,
      ownsServices: true,
    );
  }

  /// Creates a hybrid web/Chrome preview controller using **real camera**
  /// (`camera_web`) and shared [speechCoordinator] (or isolated standalone
  /// `flutter_tts` when null), while honestly keeping OCR and object detection
  /// on labeled simulated mocks (native-only ML).
  factory BlindAssistanceController.webHybrid({
    PreferencesService? preferencesService,
    SpeechCoordinator? speechCoordinator,
  }) {
    final camera = NativeCameraService();
    final AnnouncementService announcements = speechCoordinator != null
        ? CoordinatedAnnouncementService(coordinator: speechCoordinator)
        : NativeAnnouncementService();
    const haptics = FlutterHapticFeedbackService();
    return BlindAssistanceController(
      cameraService: camera,
      objectDetectionService: MockObjectDetectionService(),
      ocrService: MockOcrService(),
      announcementService: announcements,
      hapticFeedbackService: haptics,
      proximityAlertFeedbackService: DefaultProximityAlertFeedbackService(
        announcementService: announcements,
        hapticFeedbackService: haptics,
        preferencesService: preferencesService,
      ),
      preferencesService: preferencesService,
      ownsServices: true,
    );
  }

  /// Exposes a live platform camera preview widget when backed by a real camera.
  Widget? get cameraPreviewWidget {
    final service = cameraService;
    if (service is CameraPreviewProvider) {
      return (service as CameraPreviewProvider).buildPreviewWidget();
    }
    return null;
  }

  /// Coordinates camera hardware lifecycle with app foreground/background state.
  Future<void> handleAppLifecycleState(AppLifecycleState lifecycleState) async {
    final service = cameraService;
    if (service is! NativeCameraService) return;
    // On web/Chrome, losing window focus (permission dialog, DevTools, alt-tab)
    // fires `inactive`/`hidden` and must NOT dispose the active webcam stream.
    if (kIsWeb) return;
    if (lifecycleState == AppLifecycleState.inactive ||
        lifecycleState == AppLifecycleState.paused) {
      await stopSpeech();
      _update(_state.copyWith(isScanning: false));
      await service.pause();
    } else if (lifecycleState == AppLifecycleState.resumed && !_isDisposed) {
      await initialize();
    }
  }

  final CameraService cameraService;
  final ObjectDetectionService objectDetectionService;
  final OcrService ocrService;
  final AnnouncementService announcementService;
  final HapticFeedbackService hapticFeedbackService;
  final ProximityAlertFeedbackService proximityAlertFeedbackService;
  final PreferencesService? preferencesService;
  final bool ownsServices;
  final Duration minAnalysisInterval;

  BlindAssistanceState _state = const BlindAssistanceState();
  BlindAssistanceState get state => _state;

  StreamSubscription<CameraFrame>? _frameSubscription;
  DateTime? _lastAnalyzedAt;
  bool _analysisInFlight = false;
  bool _isDisposed = false;
  bool _initialized = false;

  bool get _isDemo =>
      cameraService.isSimulated ||
      objectDetectionService.isSimulated ||
      ocrService.isSimulated ||
      announcementService.isSimulated;

  Future<void> initialize() async {
    if (_isDisposed) return;
    _attachPreferencesListener();
    _syncPreferences();

    _update(
      _state.copyWith(
        loadState: FeatureLoadState.loading,
        isDemoMode: _isDemo,
        isCameraSimulated: cameraService.isSimulated,
        isAudioSimulated: announcementService.isSimulated,
        isDetectionSimulated: objectDetectionService.isSimulated,
        isOcrSimulated: ocrService.isSimulated,
        clearErrorMessage: true,
        clearUnavailableReason: true,
        statusMessage: 'Initializing camera and assistive services…',
      ),
    );

    try {
      await cameraService.initialize();
      final camStatus = cameraService.status.value;
      if (camStatus == CameraStatus.unavailable) {
        _update(
          _state.copyWith(
            loadState: FeatureLoadState.unavailable,
            cameraStatus: camStatus,
            isScanning: false,
            unavailableReason:
                'Camera hardware or plugin is unavailable on this device. Switch to Demo Mode to preview Blind & Visual Assistance.',
            clearStatusMessage: true,
          ),
        );
        return;
      }
      if (camStatus == CameraStatus.permissionDenied) {
        _update(
          _state.copyWith(
            loadState: FeatureLoadState.error,
            cameraStatus: camStatus,
            isScanning: false,
            errorMessage:
                'Camera permission was denied. Enable camera access in settings and tap Retry.',
            clearStatusMessage: true,
          ),
        );
        return;
      }
      if (camStatus == CameraStatus.error) {
        final details = cameraService is NativeCameraService
            ? (cameraService as NativeCameraService).lastError
            : null;
        _update(
          _state.copyWith(
            loadState: FeatureLoadState.error,
            cameraStatus: camStatus,
            isScanning: false,
            errorMessage: details == null || details.isEmpty
                ? 'Camera failed to start. Please tap Retry.'
                : 'Camera failed to start ($details). Please tap Retry or switch to Demo Camera.',
            clearStatusMessage: true,
          ),
        );
        return;
      }

      String? unavailableNote;
      try {
        await objectDetectionService.initialize();
      } on UnsupportedError catch (e) {
        unavailableNote = e.message ?? 'Object detection unavailable.';
      }

      try {
        await ocrService.initialize();
      } on UnsupportedError catch (e) {
        unavailableNote ??= e.message ?? 'OCR engine unavailable.';
      }

      _initialized = true;
      await _frameSubscription?.cancel();
      _frameSubscription = cameraService.frameStream.listen(
        _onFrame,
        onError: (Object error) {
          _update(
            _state.copyWith(
              loadState: FeatureLoadState.error,
              isScanning: false,
              errorMessage: 'Camera stream error: $error',
            ),
          );
        },
      );

      _update(
        _state.copyWith(
          loadState: FeatureLoadState.success,
          cameraStatus: camStatus,
          isDemoMode: _isDemo,
          isCameraSimulated: cameraService.isSimulated,
          isAudioSimulated: announcementService.isSimulated,
          isDetectionSimulated: objectDetectionService.isSimulated,
          isOcrSimulated: ocrService.isSimulated,
          unavailableReason: unavailableNote,
          statusMessage: _readyStatusMessage(),
          clearErrorMessage: true,
        ),
      );

      // Kick off one immediate preview analysis in demo/mock mode so the
      // simulated screen feels responsive. In real native detect mode, avoid
      // running a compressed JPEG `takePicture()` snapshot into TFLite — live
      // YUV420/BGRA stream frames feed inference cleanly when scanning starts.
      final isLiveNativeDetect =
          !cameraService.isSimulated &&
          !objectDetectionService.isSimulated &&
          _state.mode == BlindAssistanceMode.detectSurroundings;
      final shouldAutoScan = unavailableNote == null && !isLiveNativeDetect;
      if (shouldAutoScan) {
        await scanOnce();
      } else if (unavailableNote == null && isLiveNativeDetect) {
        _update(
          _state.copyWith(
            statusMessage:
                'Camera & TFLite ready. Tap "Start Live Scan" to detect surroundings.',
          ),
        );
      }
    } on UnsupportedError catch (e) {
      _update(
        _state.copyWith(
          loadState: FeatureLoadState.unavailable,
          isScanning: false,
          unavailableReason:
              e.message ?? 'Required hardware/plugin is unavailable.',
          clearStatusMessage: true,
        ),
      );
    } catch (e) {
      _update(
        _state.copyWith(
          loadState: FeatureLoadState.error,
          isScanning: false,
          errorMessage: 'Could not start Blind & Visual Assistance: $e',
          clearStatusMessage: true,
        ),
      );
    }
  }

  /// Whether the real hardware camera stream is currently active.
  bool get isCameraLive =>
      !cameraService.isSimulated &&
      cameraService.status.value == CameraStatus.ready;

  /// Explicitly releases the camera hardware and turns off the browser/OS
  /// recording indicator while keeping the screen ready to resume on demand.
  Future<void> pauseCamera() async {
    if (_isDisposed) return;
    await stopSpeech();
    final service = cameraService;
    if (service is NativeCameraService) {
      service.setScanningActive(false);
      _update(
        _state.copyWith(
          isScanning: false,
          cameraStatus: CameraStatus.uninitialized,
          statusMessage: 'Camera paused — hardware turned off.',
        ),
      );
      await service.pause();
    } else {
      _update(
        _state.copyWith(
          isScanning: false,
          statusMessage: 'Scanning paused.',
        ),
      );
    }
  }

  /// Re-opens the hardware camera after [pauseCamera] without starting
  /// continuous scanning automatically.
  Future<void> resumeCamera() async {
    if (_isDisposed) return;
    final service = cameraService;
    if (service is NativeCameraService &&
        service.status.value != CameraStatus.ready) {
      await _reopenHardwareCamera(startScanningAfter: false);
    }
  }

  Future<void> _reopenHardwareCamera({
    required bool startScanningAfter,
  }) async {
    final service = cameraService;
    if (service is! NativeCameraService || _isDisposed) return;
    _update(
      _state.copyWith(
        isBusy: true,
        clearErrorMessage: true,
        statusMessage: 'Starting camera…',
      ),
    );
    await service.initialize();
    if (_isDisposed) return;
    final camStatus = service.status.value;
    if (camStatus == CameraStatus.ready) {
      service.setScanningActive(startScanningAfter);
      _update(
        _state.copyWith(
          isBusy: false,
          loadState: FeatureLoadState.success,
          cameraStatus: camStatus,
          isScanning: startScanningAfter,
          statusMessage: startScanningAfter
              ? (_state.isDemoMode
                    ? 'Demo live scan active (simulated frames).'
                    : 'Live scanning active — analyzing camera stream…')
              : _readyStatusMessage(),
          clearErrorMessage: true,
        ),
      );
    } else {
      _update(
        _state.copyWith(
          isBusy: false,
          loadState: camStatus == CameraStatus.unavailable
              ? FeatureLoadState.unavailable
              : FeatureLoadState.error,
          cameraStatus: camStatus,
          isScanning: false,
          errorMessage: camStatus == CameraStatus.permissionDenied
              ? 'Camera permission was denied. Enable camera access and tap Retry.'
              : (service.lastError ?? 'Camera failed to restart.'),
        ),
      );
    }
  }

  void setMode(BlindAssistanceMode nextMode) {
    if (_state.mode == nextMode) return;
    final service = cameraService;
    if (service is NativeCameraService) {
      service.setScanningActive(false);
    }
    _update(
      _state.copyWith(
        mode: nextMode,
        isScanning: false,
        statusMessage: nextMode == BlindAssistanceMode.detectSurroundings
            ? 'Surroundings detection mode selected.'
            : 'OCR text reading mode selected.',
      ),
    );
    hapticFeedbackService.trigger(HapticPattern.light);
  }

  void toggleContinuousScan() {
    if (_state.loadState != FeatureLoadState.success) return;
    final next = !_state.isScanning;
    final service = cameraService;

    if (!next) {
      // Pausing live scan on real hardware also stops the stream and releases
      // the webcam so the browser/OS camera indicator turns off immediately.
      if (service is NativeCameraService) {
        unawaited(pauseCamera());
      } else {
        _update(
          _state.copyWith(
            isScanning: false,
            statusMessage: 'Scanning paused.',
          ),
        );
      }
      hapticFeedbackService.trigger(HapticPattern.light);
      return;
    }

    if (service is NativeCameraService &&
        service.status.value != CameraStatus.ready) {
      hapticFeedbackService.trigger(HapticPattern.light);
      unawaited(_reopenHardwareCamera(startScanningAfter: true));
      return;
    }

    if (service is NativeCameraService) {
      service.setScanningActive(true);
    }
    _update(
      _state.copyWith(
        isScanning: true,
        statusMessage: _state.isDemoMode
            ? 'Demo live scan active (simulated frames).'
            : 'Live scanning active — analyzing camera stream…',
      ),
    );
    hapticFeedbackService.trigger(HapticPattern.light);
    // Only trigger an immediate `takePicture()` snapshot in simulated/demo mode
    // (real native mode receives pre-converted YUV420/BGRA RGB tensors directly
    // on `cameraService.frameStream` without stopping the CameraX stream).
    if (cameraService.isSimulated) {
      unawaited(scanOnce());
    }
  }

  /// Captures a single frame and runs either object detection or OCR depending
  /// on the active mode.
  Future<void> scanOnce() async {
    if (_isDisposed || !_initialized || _analysisInFlight) return;
    final service = cameraService;
    if (service is NativeCameraService &&
        service.status.value != CameraStatus.ready) {
      await _reopenHardwareCamera(startScanningAfter: false);
      if (_isDisposed || service.status.value != CameraStatus.ready) {
        return;
      }
    }
    _analysisInFlight = true;
    _update(_state.copyWith(isBusy: true, clearErrorMessage: true));

    try {
      final isLiveNativeDetect =
          !cameraService.isSimulated &&
          !objectDetectionService.isSimulated &&
          _state.mode == BlindAssistanceMode.detectSurroundings;
      final CameraFrame frame;
      if (isLiveNativeDetect) {
        // Grab the next live YUV420/BGRA -> RGB tensor frame from the stream
        // instead of calling `takePicture()` (which outputs compressed JPEG).
        frame = await cameraService.frameStream.first.timeout(
          const Duration(seconds: 4),
          onTimeout: () => throw TimeoutException(
            'No live camera frame arrived yet. Try Start Live Scan.',
          ),
        );
      } else {
        frame = await cameraService.captureSnapshot();
      }
      _update(_state.copyWith(latestFrame: frame));
      if (_state.mode == BlindAssistanceMode.detectSurroundings) {
        await _runDetection(frame);
      } else {
        await _runOcr(frame);
      }
    } on TimeoutException catch (e) {
      // Keep camera ready & buttons enabled so the user can retry immediately.
      _update(
        _state.copyWith(
          loadState: FeatureLoadState.success,
          statusMessage: e.message ?? 'Timed out waiting for a live frame.',
        ),
      );
    } on UnsupportedError catch (e) {
      // Keep camera preview & Start Live Scan recoverable unless hardware
      // initialization itself failed.
      _update(
        _state.copyWith(
          loadState: _initialized
              ? FeatureLoadState.success
              : FeatureLoadState.unavailable,
          isScanning: false,
          statusMessage:
              'Scan format unsupported — tap Start Live Scan to use the live camera stream.',
          unavailableReason: _initialized
              ? null
              : (e.message ?? 'Feature unavailable on this device.'),
          clearUnavailableReason: _initialized,
        ),
      );
    } catch (e) {
      _update(
        _state.copyWith(
          loadState: FeatureLoadState.error,
          isScanning: false,
          errorMessage: 'Scan failed: $e',
        ),
      );
    } finally {
      _analysisInFlight = false;
      _update(_state.copyWith(isBusy: false));
    }
  }

  /// Captures a frame specifically for OCR regardless of current mode.
  Future<void> captureAndReadText() async {
    if (_state.mode != BlindAssistanceMode.readText) {
      setMode(BlindAssistanceMode.readText);
    }
    await scanOnce();
  }

  Future<void> repeatLastAlert() async {
    final text = _state.lastSpokenText ?? _state.latestOcr?.fullText;
    if (text == null || text.trim().isEmpty) {
      _update(
        _state.copyWith(statusMessage: 'No previous alert to repeat yet.'),
      );
      return;
    }
    // User-triggered Repeat Alert uses `SpeechPriority.explicit`, which per
    // `SpeechCoordinator` rules is never gated by `audioAlertsEnabled`.
    final outcome = await _speakText(
      text,
      priority: SpeechPriority.explicit,
      interrupt: true,
    );
    await hapticFeedbackService.trigger(HapticPattern.light);
    _update(
      _state.copyWith(
        statusMessage: _statusForOutcome(
          outcome,
          completedMessage: 'Repeated last announcement.',
        ),
      ),
    );
  }

  Future<void> readOcrResultAloud() async {
    final ocr = _state.latestOcr;
    if (ocr == null || ocr.isEmpty) {
      _update(_state.copyWith(statusMessage: 'No recognized text to read.'));
      return;
    }
    final spoken = ocr.isSimulated
        ? 'Demo text: ${ocr.fullText}'
        : ocr.fullText;
    // User-triggered "Read Aloud" uses `SpeechPriority.explicit` (preempts
    // automatic alerts and is never gated by `audioAlertsEnabled`).
    final outcome = await _speakText(
      spoken,
      priority: SpeechPriority.explicit,
      interrupt: true,
    );
    await hapticFeedbackService.trigger(HapticPattern.light);
    _update(
      _state.copyWith(
        lastSpokenText: spoken,
        statusMessage: _statusForOutcome(
          outcome,
          completedMessage: 'Reading recognized text.',
        ),
      ),
    );
  }

  Future<SpeechOutcome> _speakText(
    String text, {
    required SpeechPriority priority,
    bool interrupt = false,
  }) async {
    final ann = announcementService;
    if (ann is CoordinatedAnnouncementService) {
      return ann.speakWithPriority(
        text,
        priority: priority,
        interrupt: interrupt,
        locale: _state.preferredLocale,
      );
    }
    await ann.speak(
      text,
      interrupt: interrupt,
      locale: _state.preferredLocale,
    );
    return SpeechOutcome.completed;
  }

  String _statusForOutcome(
    SpeechOutcome outcome, {
    required String completedMessage,
  }) => switch (outcome) {
    SpeechOutcome.completed => completedMessage,
    SpeechOutcome.skippedBusy =>
      'Speech skipped because higher-priority audio is playing.',
    SpeechOutcome.skippedInactiveModule =>
      'Speech skipped because Blind Assistance is not the active module.',
    SpeechOutcome.skippedEmpty => 'No text available to speak.',
    SpeechOutcome.cancelled => 'Speech was cancelled or interrupted.',
    SpeechOutcome.unavailable =>
      'Text-to-speech is unavailable; results remain shown on screen.',
  };

  Future<void> stopSpeech() => announcementService.stop();

  Future<void> retry() => initialize();

  /// QA/demo preview helper matching Checkpoint 1 acceptance criteria so judges
  /// and reviewers can inspect all four UI states without hardware errors.
  void previewLoadState(FeatureLoadState next) {
    switch (next) {
      case FeatureLoadState.loading:
        _update(
          _state.copyWith(
            loadState: FeatureLoadState.loading,
            isScanning: false,
            clearErrorMessage: true,
            clearUnavailableReason: true,
            statusMessage: 'Preview: loading camera and models…',
          ),
        );
      case FeatureLoadState.error:
        _update(
          _state.copyWith(
            loadState: FeatureLoadState.error,
            isScanning: false,
            errorMessage:
                'Preview error: Camera permission denied. Enable camera access and tap Retry.',
            clearUnavailableReason: true,
          ),
        );
      case FeatureLoadState.unavailable:
        _update(
          _state.copyWith(
            loadState: FeatureLoadState.unavailable,
            isScanning: false,
            unavailableReason:
                'Preview unavailable: Live on-device ML & camera plugins are pending Member 1 approval.',
            clearErrorMessage: true,
          ),
        );
      case FeatureLoadState.success:
        if (_initialized) {
          _update(
            _state.copyWith(
              loadState: FeatureLoadState.success,
              clearErrorMessage: true,
              clearUnavailableReason: true,
              statusMessage: _isDemo
                  ? 'Demo preview ready (simulated).'
                  : 'Live assistance ready.',
            ),
          );
        } else {
          unawaited(initialize());
        }
    }
  }

  Future<void> _onFrame(CameraFrame frame) async {
    if (_isDisposed || !_state.isScanning || _analysisInFlight) return;
    final now = DateTime.now();
    if (_lastAnalyzedAt != null &&
        now.difference(_lastAnalyzedAt!) < minAnalysisInterval) {
      return;
    }
    _lastAnalyzedAt = now;
    _analysisInFlight = true;
    try {
      _update(_state.copyWith(latestFrame: frame));
      if (_state.mode == BlindAssistanceMode.detectSurroundings) {
        await _runDetection(frame);
      }
    } catch (e) {
      _update(
        _state.copyWith(
          isScanning: false,
          statusMessage: 'Analysis paused after error: $e',
        ),
      );
    } finally {
      _analysisInFlight = false;
    }
  }

  Future<void> _runDetection(CameraFrame frame) async {
    final result = await objectDetectionService.analyzeFrame(frame);
    debugPrint(
      'BlindAssistance detection: ${result.items.length} item(s) '
      '(simulated=${result.isSimulated})',
    );
    VisualAlertBanner? banner;
    String? lastSpoken = _state.lastSpokenText;

    if (result.items.isNotEmpty) {
      final topItem = result.items.first;
      banner = await proximityAlertFeedbackService.notify(topItem);
      if (banner != null) {
        lastSpoken = banner.message;
      }
    }

    _update(
      _state.copyWith(
        loadState: FeatureLoadState.success,
        latestDetection: result,
        activeAlert: banner,
        clearActiveAlert: result.items.isEmpty,
        lastSpokenText: lastSpoken,
        statusMessage: result.items.isEmpty
            ? (result.isSimulated
                  ? 'Demo scan: no obstacles detected in sample scene.'
                  : 'Path appears clear (heuristic check only).')
            : '${result.items.length} item(s) detected'
                  '${result.isSimulated ? ' (simulated)' : ''}.',
      ),
    );
  }

  Future<void> _runOcr(CameraFrame frame) async {
    final result = await ocrService.recognizeText(
      frame,
      languageHint: _state.preferredLocale,
    );
    String? lastSpoken = _state.lastSpokenText;
    VisualAlertBanner? banner;
    SpeechOutcome? speechOutcome;

    if (!result.isEmpty) {
      final prefix = result.isSimulated ? 'Demo text: ' : '';
      final message = '$prefix${result.fullText}';
      lastSpoken = message;
      // Triggered by the user's explicit "Read Text (OCR)" tap -> explicit.
      speechOutcome = await _speakText(
        message,
        priority: SpeechPriority.explicit,
        interrupt: true,
      );
      if (_state.hapticAlertsEnabled) {
        await hapticFeedbackService.trigger(HapticPattern.light);
      }
      if (_state.visualAlertsEnabled) {
        banner = VisualAlertBanner(
          message: result.isSimulated
              ? 'Simulated OCR captured (${result.blocks.length} lines).'
              : 'Recognized ${result.blocks.length} line(s) of text.',
          severity: HapticPattern.light,
          timestamp: result.timestamp,
          isSimulated: result.isSimulated,
        );
      }
    }

    _update(
      _state.copyWith(
        loadState: FeatureLoadState.success,
        latestOcr: result,
        activeAlert: banner,
        clearActiveAlert: result.isEmpty,
        lastSpokenText: lastSpoken,
        statusMessage: result.isEmpty
            ? 'No readable text found in frame.'
            : (speechOutcome != null &&
                  speechOutcome != SpeechOutcome.completed)
            ? _statusForOutcome(
                speechOutcome,
                completedMessage: result.isSimulated
                    ? 'Simulated OCR text ready.'
                    : 'Text recognized and kept in memory only.',
              )
            : (result.isSimulated
                  ? 'Simulated OCR text ready.'
                  : 'Text recognized and kept in memory only.'),
      ),
    );
  }

  void _attachPreferencesListener() {
    preferencesService?.state.removeListener(_syncPreferences);
    preferencesService?.state.addListener(_syncPreferences);
  }

  void _syncPreferences() {
    final prefs = preferencesService?.state.value.current;
    if (prefs == null) return;
    _update(
      _state.copyWith(
        audioAlertsEnabled: prefs.audioAlertsEnabled,
        hapticAlertsEnabled: prefs.hapticAlertsEnabled,
        visualAlertsEnabled: prefs.visualAlertsEnabled,
        sensoryFriendlyMode: prefs.sensoryFriendlyMode,
        preferredLocale: prefs.voiceLocale ?? prefs.preferredLanguage,
      ),
    );
  }

  void _update(BlindAssistanceState next) {
    if (_isDisposed) return;
    _state = next;
    notifyListeners();
  }

  String _readyStatusMessage() {
    if (!cameraService.isSimulated &&
        (objectDetectionService.isSimulated || ocrService.isSimulated)) {
      return 'Live camera & audio ready. Detections & OCR are simulated on this platform.';
    }
    if (_isDemo) {
      return 'Demo preview ready (simulated camera, detections & OCR).';
    }
    return 'Live assistance ready.';
  }

  @override
  void dispose() {
    _isDisposed = true;
    preferencesService?.state.removeListener(_syncPreferences);
    unawaited(_frameSubscription?.cancel());
    unawaited(announcementService.stop());
    if (ownsServices) {
      unawaited(cameraService.dispose());
      unawaited(objectDetectionService.dispose());
      unawaited(ocrService.dispose());
      final ann = announcementService;
      if (ann is MockAnnouncementService) {
        ann.dispose();
      } else if (ann is CoordinatedAnnouncementService) {
        // Releases only the local notifier; NEVER disposes the shared
        // SpeechCoordinator owned by AppDependencies.
        ann.dispose();
      } else if (ann is NativeAnnouncementService) {
        unawaited(ann.dispose());
      }
    }
    super.dispose();
  }
}
