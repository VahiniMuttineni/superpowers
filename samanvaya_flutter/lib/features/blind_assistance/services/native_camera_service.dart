import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/blind_assistance_models.dart';
import 'camera_frame_preprocessor.dart';
import 'camera_service.dart';

/// Optional interface implemented by [CameraService] implementations that
/// expose a live platform preview widget (e.g. Chrome webcam / Android CameraX).
abstract interface class CameraPreviewProvider {
  Widget? buildPreviewWidget();
}

/// Real cross-platform camera service built on `camera: ^0.12.2`.
///
/// - **Android (API 26+) / iOS (15.0+):** live preview, rear-camera preference,
///   real-time `startImageStream` converted to packed RGB tensor bytes
///   (`300×300×3` UINT8) via [CameraFramePreprocessor], plus `takePicture()`
///   snapshots for ML Kit OCR.
/// - **Chrome / Web:** live webcam preview via `camera_web` + periodic snapshot
///   stream when listeners subscribe.
///
/// Never persists frames to disk or database.
class NativeCameraService implements CameraService, CameraPreviewProvider {
  NativeCameraService({
    this.resolutionPreset = ResolutionPreset.medium,
    this.preferredLensDirection = CameraLensDirection.back,
    this.frameInterval = const Duration(milliseconds: 1200),
    this.tensorInputSize = 300,
  });

  final ResolutionPreset resolutionPreset;
  final CameraLensDirection preferredLensDirection;
  final Duration frameInterval;
  final int tensorInputSize;

  final ValueNotifier<CameraStatus> _status = ValueNotifier(
    CameraStatus.uninitialized,
  );
  final StreamController<CameraFrame> _frames = StreamController.broadcast();

  CameraController? _controller;
  CameraDescription? _activeDescription;
  Timer? _webCaptureTimer;
  DateTime? _lastStreamFrameAt;
  bool _isStreaming = false;
  bool _isInitializing = false;
  bool _isCapturingSnapshot = false;
  bool _isPaused = false;
  bool _isScanActive = false;
  bool _isDisposed = false;

  /// Whether periodic snapshot capture (web) is currently enabled.
  bool get isScanActive => _isScanActive;

  /// Enables or disables periodic snapshot capture on web without keeping
  /// background `takePicture()` calls running while scanning is paused.
  void setScanningActive(bool active) {
    _isScanActive = active;
    if (!active) {
      _webCaptureTimer?.cancel();
      _webCaptureTimer = null;
    } else if (kIsWeb &&
        !_isPaused &&
        !_isDisposed &&
        _status.value == CameraStatus.ready) {
      _startWebSnapshotTimer();
    }
  }

  /// Exposes the active camera metadata (e.g., `sensorOrientation`).
  CameraDescription? get activeDescription => _activeDescription;

  @override
  ValueListenable<CameraStatus> get status => _status;

  @override
  bool get isSimulated => false;

  @override
  Widget? buildPreviewWidget() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return null;
    if (kIsWeb) {
      final previewSize = controller.value.previewSize;
      final aspectRatio = (previewSize != null && previewSize.height > 0)
          ? previewSize.width / previewSize.height
          : 4 / 3;
      return ClipRect(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: 640,
            height: 640 / aspectRatio,
            child: CameraPreview(controller),
          ),
        ),
      );
    }
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller.value.previewSize?.height ?? 640,
          height: controller.value.previewSize?.width ?? 480,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  /// Optional human-readable error details from the last failed camera init.
  String? get lastError => _lastError;
  String? _lastError;

  @override
  Future<void> initialize() async {
    if (_isDisposed || _isInitializing) return;
    _isInitializing = true;
    _isPaused = false;
    _lastError = null;
    _status.value = CameraStatus.loading;

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _lastError = 'No cameras reported by this browser/device.';
        _status.value = CameraStatus.unavailable;
        return;
      }

      final selected = cameras.firstWhere(
        (c) => c.lensDirection == preferredLensDirection,
        orElse: () => cameras.first,
      );
      _activeDescription = selected;

      await _stopStreamIfActive();
      await _controller?.dispose();
      final controller = CameraController(
        selected,
        resolutionPreset,
        enableAudio: false,
        imageFormatGroup: kIsWeb
            ? null
            : (defaultTargetPlatform == TargetPlatform.iOS
                  ? ImageFormatGroup.bgra8888
                  : ImageFormatGroup.yuv420),
      );
      await controller.initialize();
      if (_isDisposed) {
        await controller.dispose();
        return;
      }
      _controller = controller;
      _status.value = CameraStatus.ready;

      if (kIsWeb) {
        if (_isScanActive) {
          _startWebSnapshotTimer();
        }
      } else {
        await _startNativeImageStream(controller, selected);
      }
    } on CameraException catch (e) {
      _lastError = '${e.code}: ${e.description ?? 'Camera error'}';
      debugPrint('NativeCameraService CameraException: $_lastError');
      final code = e.code.toLowerCase();
      if (code.contains('denied') || code.contains('access')) {
        _status.value = CameraStatus.permissionDenied;
      } else if (code.contains('notfound') || code.contains('unavailable')) {
        _status.value = CameraStatus.unavailable;
      } else {
        _status.value = CameraStatus.error;
      }
    } catch (e) {
      _lastError = '$e';
      debugPrint('NativeCameraService error: $e');
      _status.value = CameraStatus.error;
    } finally {
      _isInitializing = false;
    }
  }

  void _startWebSnapshotTimer() {
    _webCaptureTimer?.cancel();
    if (!_isScanActive || _isPaused || _isDisposed) return;
    _webCaptureTimer = Timer.periodic(frameInterval, (_) async {
      if (!_isScanActive ||
          _isPaused ||
          !_frames.hasListener ||
          _isDisposed ||
          _isCapturingSnapshot) {
        return;
      }
      if (_status.value != CameraStatus.ready) return;
      try {
        final frame = await captureSnapshot();
        if (!_frames.isClosed) _frames.add(frame);
      } catch (_) {
        // Drop failed periodic capture cleanly; explicit scan reports errors.
      }
    });
  }

  int _streamFrameCount = 0;

  Future<void> _startNativeImageStream(
    CameraController controller,
    CameraDescription description,
  ) async {
    try {
      await controller.startImageStream((CameraImage image) {
        if (!_frames.hasListener || _isDisposed || _isCapturingSnapshot) return;
        final now = DateTime.now();
        if (_lastStreamFrameAt != null &&
            now.difference(_lastStreamFrameAt!) < frameInterval) {
          return;
        }
        _lastStreamFrameAt = now;

        final rotation = CameraFramePreprocessor.resolveImageRotation(
          sensorOrientation: description.sensorOrientation,
          isFrontCamera: description.lensDirection == CameraLensDirection.front,
        );
        final rgb = _convertCameraImageToRgb(image, rotationDegrees: rotation);
        if (rgb == null || _frames.isClosed) return;

        _streamFrameCount++;
        if (_streamFrameCount == 1 || _streamFrameCount % 5 == 0) {
          debugPrint(
            'NativeCameraService stream frame #$_streamFrameCount: '
            '${image.format.group.name} ${image.width}x${image.height} '
            '-> RGB ${tensorInputSize}x$tensorInputSize (${rgb.length} B)',
          );
        }

        _frames.add(
          CameraFrame(
            bytes: rgb,
            width: tensorInputSize,
            height: tensorInputSize,
            timestamp: now,
            isSimulated: false,
            sceneLabel: 'Live camera stream frame',
          ),
        );
      });
      _isStreaming = true;
      debugPrint('NativeCameraService: live image stream started.');
    } catch (e) {
      debugPrint('NativeCameraService: startImageStream failed: $e');
      // Fall back gracefully if device driver rejects streaming.
      _isStreaming = false;
      _startWebSnapshotTimer();
    }
  }

  Uint8List? _convertCameraImageToRgb(
    CameraImage image, {
    required int rotationDegrees,
  }) {
    if (image.format.group == ImageFormatGroup.yuv420 &&
        image.planes.length >= 3) {
      final y = image.planes[0];
      final u = image.planes[1];
      final v = image.planes[2];
      return CameraFramePreprocessor.yuv420ToRgbTensor(
        yPlane: y.bytes,
        uPlane: u.bytes,
        vPlane: v.bytes,
        srcWidth: image.width,
        srcHeight: image.height,
        yRowStride: y.bytesPerRow,
        uvRowStride: u.bytesPerRow,
        uvPixelStride: u.bytesPerPixel ?? 1,
        targetSize: tensorInputSize,
        rotationDegrees: rotationDegrees,
      );
    }
    if (image.format.group == ImageFormatGroup.bgra8888 &&
        image.planes.isNotEmpty) {
      final plane = image.planes[0];
      return CameraFramePreprocessor.bgraToRgbTensor(
        bgraBytes: plane.bytes,
        srcWidth: image.width,
        srcHeight: image.height,
        bytesPerRow: plane.bytesPerRow,
        targetSize: tensorInputSize,
        rotationDegrees: rotationDegrees,
      );
    }
    return null;
  }

  Future<void> _stopStreamIfActive() async {
    final controller = _controller;
    if (_isStreaming && controller != null && controller.value.isInitialized) {
      try {
        await controller.stopImageStream();
      } catch (_) {
        // Ignore if stream was already stopped by platform lifecycle.
      }
    }
    _isStreaming = false;
  }

  /// Releases camera hardware cleanly when paused or moved to background.
  ///
  /// On web (`camera_web`), disposing the [CameraController] stops every
  /// `MediaStreamTrack` so the browser recording indicator and hardware camera
  /// LED turn off immediately.
  Future<void> pause() async {
    _isPaused = true;
    _isScanActive = false;
    _webCaptureTimer?.cancel();
    _webCaptureTimer = null;
    await _stopStreamIfActive();
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
    if (!_isDisposed && _status.value == CameraStatus.ready) {
      _status.value = CameraStatus.uninitialized;
    }
  }

  @override
  Stream<CameraFrame> get frameStream => _frames.stream;

  @override
  Future<CameraFrame> captureSnapshot() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      throw StateError('Camera is not initialized (${_status.value.name}).');
    }
    _isCapturingSnapshot = true;
    final wasStreaming = _isStreaming;
    try {
      if (wasStreaming) {
        await _stopStreamIfActive();
      }
      final xFile = await controller.takePicture();
      final bytes = await xFile.readAsBytes();
      final size = controller.value.previewSize;
      return CameraFrame(
        bytes: bytes,
        width: (size?.width ?? 640).round(),
        height: (size?.height ?? 480).round(),
        timestamp: DateTime.now(),
        isSimulated: false,
        sceneLabel: kIsWeb ? 'Live Chrome webcam frame' : 'Live camera frame',
      );
    } finally {
      _isCapturingSnapshot = false;
      final desc = _activeDescription;
      if (wasStreaming &&
          !kIsWeb &&
          !_isDisposed &&
          desc != null &&
          identical(_controller, controller)) {
        await _startNativeImageStream(controller, desc);
      }
    }
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    _webCaptureTimer?.cancel();
    await _stopStreamIfActive();
    final controller = _controller;
    _controller = null;
    await controller?.dispose();
    await _frames.close();
    _status.dispose();
  }
}
