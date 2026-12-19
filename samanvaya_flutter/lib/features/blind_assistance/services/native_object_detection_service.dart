/// Platform-safe export for `NativeObjectDetectionService`:
/// - Android/iOS/desktop (`dart.library.io`): uses `tflite_flutter` (`dart:ffi`)
/// - Web/Chrome: falls back cleanly without breaking Web compilation
library;

export 'native_object_detection_service_stub.dart'
    if (dart.library.io) 'native_object_detection_service_io.dart';
