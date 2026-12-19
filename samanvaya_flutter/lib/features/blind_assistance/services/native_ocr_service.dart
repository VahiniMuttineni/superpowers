/// Platform-safe export for `NativeOcrService`:
/// - Android/iOS/IO (`dart.library.io`): uses `google_mlkit_text_recognition`
/// - Web/Chrome: falls back cleanly without importing native-only ML Kit code
library;

export 'native_ocr_service_stub.dart'
    if (dart.library.io) 'native_ocr_service_io.dart';
