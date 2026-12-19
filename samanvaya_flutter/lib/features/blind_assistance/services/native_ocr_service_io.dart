import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/blind_assistance_models.dart';
import 'ocr_service.dart';

/// Real on-device offline OCR service powered by `google_mlkit_text_recognition`
/// (Android API 26+ & iOS 15.0+).
///
/// Writes the captured frame only to a temporary in-process file when required
/// by ML Kit and deletes it immediately in `finally`. Never persists captures.
class NativeOcrService implements OcrService {
  TextRecognizer? _recognizer;

  @override
  bool get isSimulated => false;

  @override
  Future<void> initialize() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw UnsupportedError(
        'ML Kit text recognition is only supported on Android and iOS.',
      );
    }
    _recognizer ??= TextRecognizer(script: TextRecognitionScript.latin);
  }

  @override
  Future<OcrResult> recognizeText(
    CameraFrame frame, {
    String? languageHint,
  }) async {
    if (_recognizer == null) {
      await initialize();
    }
    if (frame.bytes.isEmpty) {
      return normalizeOcrResult(
        rawBlocks: const [],
        timestamp: DateTime.now(),
        isSimulated: false,
        languageUsed: languageHint ?? 'en',
      );
    }

    File? tempFile;
    try {
      tempFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'samanvaya_ocr_${DateTime.now().microsecondsSinceEpoch}.jpg',
      );
      await tempFile.writeAsBytes(frame.bytes, flush: true);

      final inputImage = InputImage.fromFilePath(tempFile.path);
      final recognized = await _recognizer!.processImage(inputImage);

      final blocks = recognized.blocks
          .map((block) => OcrBlock(text: block.text))
          .toList(growable: false);

      return normalizeOcrResult(
        rawBlocks: blocks,
        timestamp: DateTime.now(),
        isSimulated: false,
        languageUsed: languageHint ?? 'en',
      );
    } finally {
      try {
        if (tempFile != null && await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {
        // Best-effort temp cleanup.
      }
    }
  }

  @override
  Future<void> dispose() async {
    final recognizer = _recognizer;
    _recognizer = null;
    await recognizer?.close();
  }
}
