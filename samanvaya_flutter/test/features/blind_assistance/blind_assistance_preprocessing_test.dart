import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/blind_assistance/blind_assistance.dart';

void main() {
  group('CocoLabelMap', () {
    test('skips placeholder labels and maps person/obstacle/object', () {
      final map = CocoLabelMap.fromText('person\n???\nchair\nbottle\n');
      expect(map.labelFor(0), 'person');
      expect(map.labelFor(1), isNull);
      expect(map.labelFor(2), 'chair');
      expect(map.labelFor(99), isNull);
      expect(CocoLabelMap.categoryFor('person'), DetectedCategory.person);
      expect(CocoLabelMap.categoryFor('chair'), DetectedCategory.obstacle);
      expect(CocoLabelMap.categoryFor('bottle'), DetectedCategory.object);
      expect(CocoLabelMap.formatDisplayLabel('dining table'), 'Dining table');
    });
  });

  group('DetectionTensorDecoder', () {
    test(
      'decodes EfficientDet-Lite0 style outputs with position & proximity',
      () {
        final map = CocoLabelMap.fromText(
          'person\nbicycle\ncar\n???\nchair\n',
        );
        final result = DetectionTensorDecoder.decodeOutputs(
          locations: [
            [0.10, 0.25, 0.90, 0.75], // centerX=0.50 (center), area=0.40 (near)
            [
              0.40,
              0.02,
              0.80,
              0.30,
            ], // centerX=0.16 (left), area=0.112 (medium)
            [0.10, 0.70, 0.20, 0.90], // filtered out by threshold
            [0.10, 0.70, 0.40, 0.90], // placeholder class skipped
          ],
          classes: [0, 4, 2, 3],
          scores: [0.92, 0.76, 0.20, 0.85],
          detectionCount: 4,
          labelMap: map,
        );

        expect(result.isSimulated, isFalse);
        expect(result.isApproximate, isTrue);
        expect(result.items.length, 2);

        expect(result.items[0].label, 'Person');
        expect(result.items[0].category, DetectedCategory.person);
        expect(result.items[0].relativePosition, RelativePosition.center);
        expect(result.items[0].proximityHint, ProximityLevel.near);

        expect(result.items[1].label, 'Chair');
        expect(result.items[1].category, DetectedCategory.obstacle);
        expect(result.items[1].relativePosition, RelativePosition.left);
        expect(result.items[1].proximityHint, ProximityLevel.medium);
      },
    );
  });

  group('CameraFramePreprocessor', () {
    test('converts YUV420 and BGRA8888 frames to expected RGB tensor size', () {
      final y = Uint8List(16 * 16)..fillRange(0, 16 * 16, 128);
      final u = Uint8List(8 * 8)..fillRange(0, 8 * 8, 128);
      final v = Uint8List(8 * 8)..fillRange(0, 8 * 8, 128);
      final yuvTensor = CameraFramePreprocessor.yuv420ToRgbTensor(
        yPlane: y,
        uPlane: u,
        vPlane: v,
        srcWidth: 16,
        srcHeight: 16,
        yRowStride: 16,
        uvRowStride: 8,
        uvPixelStride: 1,
        targetSize: 8,
        rotationDegrees: 90,
      );
      expect(yuvTensor.length, 8 * 8 * 3);
      expect(yuvTensor[0], inInclusiveRange(126, 130));

      final bgra = Uint8List(4 * 4 * 4);
      // Set pixel (0,0) to B=10, G=20, R=30, A=255.
      bgra[0] = 10;
      bgra[1] = 20;
      bgra[2] = 30;
      bgra[3] = 255;
      final bgraTensor = CameraFramePreprocessor.bgraToRgbTensor(
        bgraBytes: bgra,
        srcWidth: 4,
        srcHeight: 4,
        bytesPerRow: 16,
        targetSize: 4,
      );
      expect(bgraTensor.length, 4 * 4 * 3);
      expect(bgraTensor.sublist(0, 3), [30, 20, 10]);

      final batch = CameraFramePreprocessor.packUint8Batch4D(
        bgraTensor,
        size: 4,
      );
      expect(batch.length, 1);
      expect(batch[0].length, 4);
      expect(batch[0][0].length, 4);
      expect(batch[0][0][0], [30, 20, 10]);
    });

    test('resolves image rotation for rear and front cameras', () {
      expect(
        CameraFramePreprocessor.resolveImageRotation(
          sensorOrientation: 90,
          deviceDegrees: 0,
        ),
        90,
      );
      expect(
        CameraFramePreprocessor.resolveImageRotation(
          sensorOrientation: 90,
          deviceDegrees: 90,
        ),
        0,
      );
      expect(
        CameraFramePreprocessor.resolveImageRotation(
          sensorOrientation: 270,
          deviceDegrees: 90,
          isFrontCamera: true,
        ),
        0,
      );
    });
  });

  group('Bundled SSD MobileNet v1 assets', () {
    test('labelmap.txt maps classIndexOffset=1 to person and chair', () {
      final file = File('assets/blind_assistance/labelmap.txt');
      expect(file.existsSync(), isTrue);
      final map = CocoLabelMap.fromText(file.readAsStringSync());
      expect(map.labels.length, 91);
      expect(map.labelFor(0, offset: 1), 'person');
      expect(map.labelFor(61, offset: 1), 'chair');
      expect(CocoLabelMap.categoryFor('person'), DetectedCategory.person);
      expect(CocoLabelMap.categoryFor('chair'), DetectedCategory.obstacle);

      final modelFile = File('assets/blind_assistance/ssd_mobilenet_v1.tflite');
      expect(modelFile.existsSync(), isTrue);
      final bytes = modelFile.readAsBytesSync();
      expect(bytes.length, 4183312);
      // TFLite FlatBuffer identifier 'TFL3' sits at bytes 4..7.
      expect(String.fromCharCodes(bytes.sublist(4, 8)), 'TFL3');
    });
  });
}
