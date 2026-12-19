import 'dart:typed_data';

/// Pure-Dart preprocessing utilities for converting mobile camera planes into
/// EfficientDet-Lite0 (`[1, 320, 320, 3]` UINT8 RGB) tensors and resolving
/// ML Kit rotation angles — zero extra `image` package dependency required
/// for live camera stream inference!
abstract final class CameraFramePreprocessor {
  static const int efficientDetLite0InputSize = 320;

  /// Converts an Android `YUV_420_888` camera frame into a rotated, resized,
  /// packed RGB `Uint8List` of length `targetWidth * targetHeight * 3`.
  ///
  /// [rotationDegrees] must be `0`, `90`, `180`, or `270` (clockwise).
  static Uint8List yuv420ToRgbTensor({
    required Uint8List yPlane,
    required Uint8List uPlane,
    required Uint8List vPlane,
    required int srcWidth,
    required int srcHeight,
    required int yRowStride,
    required int uvRowStride,
    required int uvPixelStride,
    int targetSize = efficientDetLite0InputSize,
    int rotationDegrees = 0,
  }) {
    final normalizedRotation = _normalizeRotation(rotationDegrees);
    final rotatedWidth = (normalizedRotation == 90 || normalizedRotation == 270)
        ? srcHeight
        : srcWidth;
    final rotatedHeight =
        (normalizedRotation == 90 || normalizedRotation == 270)
        ? srcWidth
        : srcHeight;

    final output = Uint8List(targetSize * targetSize * 3);
    var outIndex = 0;

    for (var ty = 0; ty < targetSize; ty++) {
      final ry = (ty * rotatedHeight) ~/ targetSize;
      for (var tx = 0; tx < targetSize; tx++) {
        final rx = (tx * rotatedWidth) ~/ targetSize;

        final int sx;
        final int sy;
        switch (normalizedRotation) {
          case 90:
            sx = ry;
            sy = srcHeight - 1 - rx;
          case 180:
            sx = srcWidth - 1 - rx;
            sy = srcHeight - 1 - ry;
          case 270:
            sx = srcWidth - 1 - ry;
            sy = rx;
          default:
            sx = rx;
            sy = ry;
        }

        final clampedX = sx.clamp(0, srcWidth - 1);
        final clampedY = sy.clamp(0, srcHeight - 1);
        final yIndex = clampedY * yRowStride + clampedX;
        final uvIndex =
            (clampedY >> 1) * uvRowStride + (clampedX >> 1) * uvPixelStride;

        final y = yPlane[yIndex] & 0xFF;
        final u = (uPlane[uvIndex] & 0xFF) - 128;
        final v = (vPlane[uvIndex] & 0xFF) - 128;

        // Standard BT.601 YUV -> RGB integer approximation.
        final r = (y + ((1436 * v) >> 10)).clamp(0, 255);
        final g = (y - ((352 * u + 731 * v) >> 10)).clamp(0, 255);
        final b = (y + ((1815 * u) >> 10)).clamp(0, 255);

        output[outIndex++] = r;
        output[outIndex++] = g;
        output[outIndex++] = b;
      }
    }
    return output;
  }

  /// Converts an iOS `BGRA8888` camera buffer into a rotated, resized RGB
  /// `Uint8List` of length `targetSize * targetSize * 3`.
  static Uint8List bgraToRgbTensor({
    required Uint8List bgraBytes,
    required int srcWidth,
    required int srcHeight,
    required int bytesPerRow,
    int targetSize = efficientDetLite0InputSize,
    int rotationDegrees = 0,
  }) {
    final normalizedRotation = _normalizeRotation(rotationDegrees);
    final rotatedWidth = (normalizedRotation == 90 || normalizedRotation == 270)
        ? srcHeight
        : srcWidth;
    final rotatedHeight =
        (normalizedRotation == 90 || normalizedRotation == 270)
        ? srcWidth
        : srcHeight;

    final output = Uint8List(targetSize * targetSize * 3);
    var outIndex = 0;

    for (var ty = 0; ty < targetSize; ty++) {
      final ry = (ty * rotatedHeight) ~/ targetSize;
      for (var tx = 0; tx < targetSize; tx++) {
        final rx = (tx * rotatedWidth) ~/ targetSize;

        final int sx;
        final int sy;
        switch (normalizedRotation) {
          case 90:
            sx = ry;
            sy = srcHeight - 1 - rx;
          case 180:
            sx = srcWidth - 1 - rx;
            sy = srcHeight - 1 - ry;
          case 270:
            sx = srcWidth - 1 - ry;
            sy = rx;
          default:
            sx = rx;
            sy = ry;
        }

        final clampedX = sx.clamp(0, srcWidth - 1);
        final clampedY = sy.clamp(0, srcHeight - 1);
        final offset = clampedY * bytesPerRow + clampedX * 4;

        final b = bgraBytes[offset];
        final g = bgraBytes[offset + 1];
        final r = bgraBytes[offset + 2];

        output[outIndex++] = r;
        output[outIndex++] = g;
        output[outIndex++] = b;
      }
    }
    return output;
  }

  /// Resolves clockwise image rotation (degrees) needed by ML Kit OCR and
  /// TFLite inference from camera [sensorOrientation] and UI [deviceDegrees].
  static int resolveImageRotation({
    required int sensorOrientation,
    int deviceDegrees = 0,
    bool isFrontCamera = false,
  }) {
    if (isFrontCamera) {
      return (sensorOrientation + deviceDegrees) % 360;
    }
    return (sensorOrientation - deviceDegrees + 360) % 360;
  }

  /// Packs a flat `H*W*3` RGB `Uint8List` into the nested `[1][H][W][3]` list
  /// shape expected by `tflite_flutter` `Interpreter.runForMultipleInputs`.
  static List<List<List<List<int>>>> packUint8Batch4D(
    Uint8List rgbBytes, {
    int size = efficientDetLite0InputSize,
  }) {
    var cursor = 0;
    return [
      List.generate(
        size,
        (_) => List.generate(
          size,
          (_) => [
            rgbBytes[cursor++],
            rgbBytes[cursor++],
            rgbBytes[cursor++],
          ],
          growable: false,
        ),
        growable: false,
      ),
    ];
  }

  static int _normalizeRotation(int degrees) {
    final mod = ((degrees % 360) + 360) % 360;
    if (mod >= 45 && mod < 135) return 90;
    if (mod >= 135 && mod < 225) return 180;
    if (mod >= 225 && mod < 315) return 270;
    return 0;
  }
}
