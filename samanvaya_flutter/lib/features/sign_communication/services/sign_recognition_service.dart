import '../models/sign_recognition_result.dart';

/// On-device limited gesture recognition contract (Section 6.3 of
/// `docs/api_contracts.md`).
///
/// Scope is intentionally restricted to a small predefined ISL gesture
/// vocabulary; unsupported gestures must emit `isSupported: false`.
abstract interface class SignRecognitionService {
  List<String> get supportedGestures;

  Future<void> initialize();

  Stream<SignRecognitionResult> startRecognition();

  Future<void> stopRecognition();

  Future<void> dispose();
}
