import '../models/blind_assistance_models.dart';
import 'ocr_service.dart';

/// Web/unsupported-platform stub for `NativeOcrService` so Chrome builds cleanly
/// without importing `google_mlkit_text_recognition` (`dart:io` native plugin).
class NativeOcrService implements OcrService {
  @override
  bool get isSimulated => false;

  @override
  Future<void> initialize() async {
    throw UnsupportedError(
      'ML Kit OCR runs on Android/iOS devices only. Web preview uses simulated OCR.',
    );
  }

  @override
  Future<OcrResult> recognizeText(CameraFrame frame, {String? languageHint}) {
    throw UnsupportedError(
      'ML Kit OCR is unavailable on this platform.',
    );
  }

  @override
  Future<void> dispose() async {}
}
