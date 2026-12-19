import '../models/blind_assistance_models.dart';

/// Local Dart interface for on-device object & person detection
/// (`docs/api_contracts.md`).
abstract interface class ObjectDetectionService {
  /// True when detections come from mock/demo scenarios instead of an ML model.
  bool get isSimulated;

  Future<void> initialize();
  Future<DetectionResult> analyzeFrame(CameraFrame frame);
  Future<void> dispose();
}

/// Shared filtering and sorting helper for object/person detection results.
abstract final class DetectionPostProcessor {
  static const double defaultConfidenceThreshold = 0.45;

  /// Filters out low-confidence items and sorts by urgency (near + person first).
  static List<DetectedItem> filterAndSort(
    List<DetectedItem> rawItems, {
    double threshold = defaultConfidenceThreshold,
  }) {
    final filtered = rawItems
        .where((item) => item.confidence >= threshold)
        .toList(growable: false);

    filtered.sort((a, b) {
      final proxCompare = _proximityRank(
        a.proximityHint,
      ).compareTo(_proximityRank(b.proximityHint));
      if (proxCompare != 0) return proxCompare;
      final catCompare = _categoryRank(
        a.category,
      ).compareTo(_categoryRank(b.category));
      if (catCompare != 0) return catCompare;
      return b.confidence.compareTo(a.confidence);
    });
    return filtered;
  }

  static int _proximityRank(ProximityLevel level) => switch (level) {
    ProximityLevel.near => 0,
    ProximityLevel.medium => 1,
    ProximityLevel.far => 2,
    ProximityLevel.unknown => 3,
  };

  static int _categoryRank(DetectedCategory category) => switch (category) {
    DetectedCategory.obstacle => 0,
    DetectedCategory.person => 1,
    DetectedCategory.object => 2,
  };

  /// Computes a rough left/center/right hint from a normalized horizontal center.
  static RelativePosition positionFromNormalizedCenterX(double centerX) {
    if (centerX < 0.35) return RelativePosition.left;
    if (centerX > 0.65) return RelativePosition.right;
    return RelativePosition.center;
  }

  /// Computes an approximate proximity bucket from relative bounding-box area.
  /// Heuristic only — NOT an accurate physical distance measurement.
  static ProximityLevel proximityFromAreaRatio(double areaRatio) {
    if (areaRatio.isNaN || areaRatio <= 0) return ProximityLevel.unknown;
    if (areaRatio >= 0.25) return ProximityLevel.near;
    if (areaRatio >= 0.08) return ProximityLevel.medium;
    return ProximityLevel.far;
  }
}

/// Honest fallback used when an on-device ML plugin/model is not enabled.
class UnavailableObjectDetectionService implements ObjectDetectionService {
  @override
  bool get isSimulated => false;

  @override
  Future<void> initialize() async {
    throw UnsupportedError(
      'On-device object detection plugin is not added yet (pending Member 1 dependency approval).',
    );
  }

  @override
  Future<DetectionResult> analyzeFrame(CameraFrame frame) {
    throw UnsupportedError('Object detection model unavailable.');
  }

  @override
  Future<void> dispose() async {}
}

/// Simulated detection service for Chrome preview & unit tests.
/// All returned items carry `isSimulated: true`.
class MockObjectDetectionService implements ObjectDetectionService {
  MockObjectDetectionService({
    this.confidenceThreshold =
        DetectionPostProcessor.defaultConfidenceThreshold,
    this.shouldThrowOnAnalyze = false,
  });

  final double confidenceThreshold;
  bool shouldThrowOnAnalyze;
  int _cursor = 0;

  static const List<List<DetectedItem>> _demoScenarios = [
    [
      DetectedItem(
        label: 'Person',
        category: DetectedCategory.person,
        confidence: 0.91,
        relativePosition: RelativePosition.center,
        proximityHint: ProximityLevel.near,
        isSimulated: true,
      ),
      DetectedItem(
        label: 'Chair',
        category: DetectedCategory.obstacle,
        confidence: 0.78,
        relativePosition: RelativePosition.left,
        proximityHint: ProximityLevel.medium,
        isSimulated: true,
      ),
      DetectedItem(
        label: 'Low-confidence shadow',
        category: DetectedCategory.object,
        confidence: 0.29,
        relativePosition: RelativePosition.right,
        proximityHint: ProximityLevel.far,
        isSimulated: true,
      ),
    ],
    [
      DetectedItem(
        label: 'Chair',
        category: DetectedCategory.obstacle,
        confidence: 0.84,
        relativePosition: RelativePosition.left,
        proximityHint: ProximityLevel.near,
        isSimulated: true,
      ),
      DetectedItem(
        label: 'Table',
        category: DetectedCategory.obstacle,
        confidence: 0.73,
        relativePosition: RelativePosition.right,
        proximityHint: ProximityLevel.medium,
        isSimulated: true,
      ),
    ],
    [
      DetectedItem(
        label: 'Doorway',
        category: DetectedCategory.object,
        confidence: 0.88,
        relativePosition: RelativePosition.center,
        proximityHint: ProximityLevel.medium,
        isSimulated: true,
      ),
      DetectedItem(
        label: 'Person',
        category: DetectedCategory.person,
        confidence: 0.67,
        relativePosition: RelativePosition.right,
        proximityHint: ProximityLevel.far,
        isSimulated: true,
      ),
    ],
    [],
  ];

  @override
  bool get isSimulated => true;

  @override
  Future<void> initialize() async {}

  @override
  Future<DetectionResult> analyzeFrame(CameraFrame frame) async {
    if (shouldThrowOnAnalyze) {
      throw Exception('Simulated object detection failure.');
    }
    final raw = _demoScenarios[_cursor % _demoScenarios.length];
    _cursor++;
    final filtered = DetectionPostProcessor.filterAndSort(
      raw,
      threshold: confidenceThreshold,
    );
    return DetectionResult(
      items: filtered,
      timestamp: DateTime.now(),
      isApproximate: true,
      isSimulated: true,
      modelLabel: 'Mock COCO Demo (simulated)',
    );
  }

  @override
  Future<void> dispose() async {}
}
