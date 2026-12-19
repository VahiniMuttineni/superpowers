import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../models/blind_assistance_models.dart';
import 'camera_frame_preprocessor.dart';
import 'detection_tensor_decoder.dart';
import 'object_detection_service.dart';

/// Real on-device COCO object & person detector using `tflite_flutter: ^0.12.1`.
///
/// Designed for standard post-NMS SSD MobileNet v1 quantized COCO models
/// (`[1, 300, 300, 3]` UINT8 input → 4 output tensors: `locations`, `classes`,
/// `scores`, `count`). Inspects tensor shapes at load time so mismatched models
/// fail cleanly instead of crashing.
///
/// NOTE: On Android/iOS, `pubspec.yaml` must register the model & label assets
/// under `flutter.assets` (managed by Member 1).
class NativeObjectDetectionService implements ObjectDetectionService {
  NativeObjectDetectionService({
    this.modelAssetPath = 'assets/blind_assistance/ssd_mobilenet_v1.tflite',
    this.labelAssetPath = 'assets/blind_assistance/labelmap.txt',
    this.confidenceThreshold =
        DetectionPostProcessor.defaultConfidenceThreshold,
    this.classIndexOffset = 1,
  });

  final String modelAssetPath;
  final String labelAssetPath;
  final double confidenceThreshold;

  /// Classic `coco_ssd_mobilenet_v1_1.0_quant` outputs 0-based class IDs where
  /// line 0 of `labelmap.txt` is `'???'` (`person` is at line 1 → offset `1`).
  final int classIndexOffset;

  Interpreter? _interpreter;
  CocoLabelMap? _labelMap;
  int _inputSize = 300;
  int _maxDetections = 10;

  @override
  bool get isSimulated => false;

  @override
  Future<void> initialize() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw UnsupportedError(
        'Native camera TFLite detection targets Android and iOS devices.',
      );
    }

    try {
      final rawLabels = await rootBundle.loadString(labelAssetPath);
      _labelMap = CocoLabelMap.fromText(rawLabels);
      final interpreter = await Interpreter.fromAsset(modelAssetPath);
      interpreter.allocateTensors();
      final inputShape = interpreter.getInputTensor(0).shape;
      if (inputShape.length != 4 || inputShape[1] != inputShape[2]) {
        interpreter.close();
        throw UnsupportedError(
          'Unexpected TFLite input shape: $inputShape. Expected [1, N, N, 3].',
        );
      }
      final outputs = interpreter.getOutputTensors();
      if (outputs.length < 4) {
        interpreter.close();
        throw UnsupportedError(
          'Model exports ${outputs.length} output tensor(s). Expected a '
          'post-NMS 4-tensor SSD/EfficientDet model (locations, classes, '
          'scores, count).',
        );
      }

      _inputSize = inputShape[1];
      final locShape = outputs[0].shape;
      _maxDetections = locShape.length >= 2 ? locShape[1] : 10;
      _interpreter = interpreter;
    } catch (e) {
      if (e is UnsupportedError) rethrow;
      throw UnsupportedError(
        'Could not load TFLite model ($modelAssetPath). Ensure Member 1 '
        'registered assets/blind_assistance/ in pubspec.yaml. Details: $e',
      );
    }
  }

  /// Runs inference on an already-converted packed RGB tensor (`size*size*3`
  /// bytes, UINT8 `0..255`). Use [CameraFramePreprocessor.yuv420ToRgbTensor] or
  /// [CameraFramePreprocessor.bgraToRgbTensor] to produce this buffer from a
  /// live `CameraImage` without extra decoding dependencies.
  DetectionResult analyzeRgbTensor(Uint8List rgbTensor) {
    final interpreter = _interpreter;
    final labelMap = _labelMap;
    if (interpreter == null || labelMap == null) {
      throw UnsupportedError('TFLite interpreter is not initialized.');
    }

    final input = CameraFramePreprocessor.packUint8Batch4D(
      rgbTensor,
      size: _inputSize,
    );

    final locations = List.generate(
      1,
      (_) => List.generate(_maxDetections, (_) => List<double>.filled(4, 0.0)),
    );
    final classes = List.generate(
      1,
      (_) => List<double>.filled(_maxDetections, 0),
    );
    final scores = List.generate(
      1,
      (_) => List<double>.filled(_maxDetections, 0),
    );
    final count = List<double>.filled(1, 0);

    interpreter.runForMultipleInputs(
      [input],
      {
        0: locations,
        1: classes,
        2: scores,
        3: count,
      },
    );

    final result = DetectionTensorDecoder.decodeOutputs(
      locations: locations[0],
      classes: classes[0],
      scores: scores[0],
      detectionCount: count[0].round(),
      labelMap: labelMap,
      classIndexOffset: classIndexOffset,
      confidenceThreshold: confidenceThreshold,
      modelLabel: 'SSD MobileNet v1 INT8 (COCO)',
    );
    debugPrint(
      'NativeObjectDetectionService: inference ok -> '
      '${result.items.length} item(s) above $confidenceThreshold',
    );
    return result;
  }

  @override
  Future<DetectionResult> analyzeFrame(CameraFrame frame) async {
    // Expects raw pre-converted packed RGB bytes (length == inputSize^2 * 3)
    // from live camera stream preprocessing. Encoded JPEG snapshots require
    // an image decoder package (e.g. `package:image`) if used instead of stream.
    final expectedLength = _inputSize * _inputSize * 3;
    if (frame.bytes.length == expectedLength) {
      return analyzeRgbTensor(frame.bytes);
    }
    throw UnsupportedError(
      'Snapshot byte format (${frame.bytes.length} bytes) needs either a live '
      'YUV420/BGRA stream frame via CameraFramePreprocessor or the optional '
      '`image` decoder package for JPEG snapshots.',
    );
  }

  @override
  Future<void> dispose() async {
    _interpreter?.close();
    _interpreter = null;
  }
}
