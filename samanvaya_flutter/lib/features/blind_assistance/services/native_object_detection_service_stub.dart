import '../models/blind_assistance_models.dart';
import 'object_detection_service.dart';

/// Web/unsupported-platform stub so Chrome compiles cleanly without `dart:ffi`
/// (`tflite_flutter` is native-only).
class NativeObjectDetectionService implements ObjectDetectionService {
  NativeObjectDetectionService({
    this.modelAssetPath = 'assets/blind_assistance/ssd_mobilenet_v1.tflite',
    this.labelAssetPath = 'assets/blind_assistance/labelmap.txt',
    this.confidenceThreshold =
        DetectionPostProcessor.defaultConfidenceThreshold,
  });

  final String modelAssetPath;
  final String labelAssetPath;
  final double confidenceThreshold;

  @override
  bool get isSimulated => false;

  @override
  Future<void> initialize() async {
    throw UnsupportedError(
      'TFLite object detection runs on native Android/iOS devices only. '
      'Web preview uses simulated detections.',
    );
  }

  @override
  Future<DetectionResult> analyzeFrame(CameraFrame frame) {
    throw UnsupportedError(
      'TFLite object detection is unavailable on this platform.',
    );
  }

  @override
  Future<void> dispose() async {}
}
