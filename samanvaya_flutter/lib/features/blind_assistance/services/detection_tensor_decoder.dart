import '../models/blind_assistance_models.dart';
import 'object_detection_service.dart';

/// Parses and maps COCO class labels from `assets/blind_assistance/labelmap.txt`.
class CocoLabelMap {
  CocoLabelMap(this.labels);

  /// Parses newline-delimited labels, preserving blank lines/placeholders so
  /// tensor class indices remain aligned with the model metadata.
  factory CocoLabelMap.fromText(String rawText) {
    final lines = rawText
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map((line) => line.trim())
        .toList(growable: false);
    // Drop only trailing empty lines after the final label.
    var end = lines.length;
    while (end > 0 && lines[end - 1].isEmpty) {
      end--;
    }
    return CocoLabelMap(lines.sublist(0, end));
  }

  final List<String> labels;

  /// Returns a human-readable label for [classIndex] (with optional [offset]).
  /// Returns `null` for background/placeholder entries (`???`, empty).
  String? labelFor(int classIndex, {int offset = 0}) {
    final idx = classIndex + offset;
    if (idx < 0 || idx >= labels.length) return null;
    final raw = labels[idx];
    if (raw.isEmpty || raw == '???' || raw.toLowerCase() == 'background') {
      return null;
    }
    return raw;
  }

  static const Set<String> _obstacleLabels = {
    'chair',
    'couch',
    'bed',
    'dining table',
    'toilet',
    'bench',
    'potted plant',
    'suitcase',
    'bicycle',
    'car',
    'motorcycle',
    'bus',
    'truck',
    'fire hydrant',
    'stop sign',
    'parking meter',
    'stairs',
    'door',
  };

  /// Maps a COCO label string into Samanvaya's [DetectedCategory].
  static DetectedCategory categoryFor(String label) {
    final lower = label.trim().toLowerCase();
    if (lower == 'person') return DetectedCategory.person;
    if (_obstacleLabels.contains(lower)) return DetectedCategory.obstacle;
    return DetectedCategory.object;
  }

  /// Formats e.g. `"dining table"` → `"Dining table"`.
  static String formatDisplayLabel(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
}

/// Decodes standard EfficientDet-Lite0 / SSD MobileNet post-NMS TFLite outputs
/// into filtered, prioritized [DetectionResult] objects.
///
/// Expected post-NMS tensors:
/// - `locations`: `[N][4]` normalized `[ymin, xmin, ymax, xmax]` in `0.0..1.0`
/// - `classes`: `[N]` numeric class indices
/// - `scores`: `[N]` confidence scores in `0.0..1.0`
/// - `detectionCount`: number of valid detections (clamped to buffer lengths)
abstract final class DetectionTensorDecoder {
  static DetectionResult decodeOutputs({
    required List<List<double>> locations,
    required List<num> classes,
    required List<num> scores,
    required int detectionCount,
    required CocoLabelMap labelMap,
    int classIndexOffset = 0,
    double confidenceThreshold =
        DetectionPostProcessor.defaultConfidenceThreshold,
    String modelLabel = 'EfficientDet-Lite0 INT8 (COCO)',
    DateTime? timestamp,
  }) {
    final maxCount = [
      detectionCount,
      locations.length,
      classes.length,
      scores.length,
    ].reduce((a, b) => a < b ? a : b);

    final rawItems = <DetectedItem>[];
    for (var i = 0; i < maxCount; i++) {
      final score = scores[i].toDouble();
      if (score.isNaN || score < confidenceThreshold) continue;

      final classId = classes[i].toInt();
      final rawLabel = labelMap.labelFor(classId, offset: classIndexOffset);
      if (rawLabel == null) continue;

      final box = locations[i];
      if (box.length < 4) continue;
      final yMin = box[0].clamp(0.0, 1.0);
      final xMin = box[1].clamp(0.0, 1.0);
      final yMax = box[2].clamp(0.0, 1.0);
      final xMax = box[3].clamp(0.0, 1.0);

      final width = (xMax - xMin).clamp(0.0, 1.0);
      final height = (yMax - yMin).clamp(0.0, 1.0);
      final centerX = xMin + width * 0.5;
      final areaRatio = width * height;

      rawItems.add(
        DetectedItem(
          label: CocoLabelMap.formatDisplayLabel(rawLabel),
          category: CocoLabelMap.categoryFor(rawLabel),
          confidence: score.clamp(0.0, 1.0),
          relativePosition:
              DetectionPostProcessor.positionFromNormalizedCenterX(
                centerX,
              ),
          proximityHint: DetectionPostProcessor.proximityFromAreaRatio(
            areaRatio,
          ),
          isSimulated: false,
        ),
      );
    }

    return DetectionResult(
      items: DetectionPostProcessor.filterAndSort(
        rawItems,
        threshold: confidenceThreshold,
      ),
      timestamp: timestamp ?? DateTime.now(),
      isApproximate: true,
      isSimulated: false,
      modelLabel: modelLabel,
    );
  }
}
