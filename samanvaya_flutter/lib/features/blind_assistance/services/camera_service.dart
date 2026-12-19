import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/blind_assistance_models.dart';

/// Local Dart interface for camera preview/frame capture (`docs/api_contracts.md`).
abstract interface class CameraService {
  ValueListenable<CameraStatus> get status;

  /// True when frames come from a simulated/demo source rather than hardware.
  bool get isSimulated;

  Future<void> initialize();
  Stream<CameraFrame> get frameStream;
  Future<CameraFrame> captureSnapshot();
  Future<void> dispose();
}

/// Honest fallback when native camera plugin or hardware is unavailable
/// (e.g. pending shared camera dependency from Member 1 or unsupported platform).
class UnavailableCameraService implements CameraService {
  UnavailableCameraService({
    this.reason =
        'Live camera plugin is not enabled yet. Use Demo Mode or ask Member 1 to approve the shared camera plugin.',
  });

  final String reason;
  final ValueNotifier<CameraStatus> _status = ValueNotifier(
    CameraStatus.uninitialized,
  );
  final StreamController<CameraFrame> _frames = StreamController.broadcast();

  @override
  ValueListenable<CameraStatus> get status => _status;

  @override
  bool get isSimulated => false;

  @override
  Future<void> initialize() async {
    _status.value = CameraStatus.unavailable;
  }

  @override
  Stream<CameraFrame> get frameStream => _frames.stream;

  @override
  Future<CameraFrame> captureSnapshot() {
    throw StateError(reason);
  }

  @override
  Future<void> dispose() async {
    await _frames.close();
    _status.dispose();
  }
}

/// Synthetic camera implementation for Chrome preview, tests, and hardware-free
/// development. Always labels emitted frames with `isSimulated: true`.
class MockCameraService implements CameraService {
  MockCameraService({
    this.initialStatus = CameraStatus.ready,
    this.frameInterval = const Duration(milliseconds: 1600),
    this.simulatedDelay = const Duration(milliseconds: 200),
  });

  CameraStatus initialStatus;
  final Duration frameInterval;
  final Duration simulatedDelay;

  final ValueNotifier<CameraStatus> _status = ValueNotifier(
    CameraStatus.uninitialized,
  );
  final StreamController<CameraFrame> _frames = StreamController.broadcast();
  Timer? _timer;
  int _sceneIndex = 0;

  static const List<String> _demoScenes = [
    'Demo Hallway — Person ahead',
    'Demo Office — Chair to your left',
    'Demo Entrance — Doorway & exit sign',
    'Demo Clear Path — Open walkway',
  ];

  @override
  ValueListenable<CameraStatus> get status => _status;

  @override
  bool get isSimulated => true;

  @override
  Future<void> initialize() async {
    _status.value = CameraStatus.loading;
    await Future<void>.delayed(simulatedDelay);
    _status.value = initialStatus;

    _timer?.cancel();
    if (initialStatus == CameraStatus.ready) {
      _emitFrame();
      _timer = Timer.periodic(frameInterval, (_) => _emitFrame());
    }
  }

  @override
  Stream<CameraFrame> get frameStream => _frames.stream;

  @override
  Future<CameraFrame> captureSnapshot() async {
    if (_status.value != CameraStatus.ready) {
      throw StateError('Camera is not ready (${_status.value.name}).');
    }
    return _buildFrame();
  }

  void _emitFrame() {
    if (_frames.isClosed || _status.value != CameraStatus.ready) return;
    _frames.add(_buildFrame());
  }

  CameraFrame _buildFrame() {
    final label = _demoScenes[_sceneIndex % _demoScenes.length];
    _sceneIndex++;
    return CameraFrame(
      bytes: Uint8List(0),
      width: 640,
      height: 480,
      timestamp: DateTime.now(),
      isSimulated: true,
      sceneLabel: label,
    );
  }

  /// Helper for widget tests / QA previews to force status transitions.
  void setStatusForTesting(CameraStatus nextStatus) {
    _status.value = nextStatus;
    if (nextStatus != CameraStatus.ready) {
      _timer?.cancel();
    }
  }

  @override
  Future<void> dispose() async {
    _timer?.cancel();
    await _frames.close();
    _status.dispose();
  }
}
