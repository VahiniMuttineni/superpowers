import 'speech_to_text_factory_stub.dart'
    if (dart.library.js_interop) 'speech_to_text_factory_web.dart'
    as platform;
import 'speech_to_text_service.dart';

/// Creates the platform default [SpeechToTextService]:
/// - On Web (`dart.library.js_interop`), uses the browser's Web Speech API
///   (`SpeechRecognition` / `webkitSpeechRecognition`) when available and
///   reports honest unavailability otherwise.
/// - On non-web targets / headless VM tests, falls back to the non-fabricating
///   `MockSpeechToTextService`.
SpeechToTextService createDefaultSpeechToTextService() =>
    platform.createDefaultSpeechToTextService();

/// Disposes an owned service created by [createDefaultSpeechToTextService].
void disposeSpeechToTextService(SpeechToTextService service) =>
    platform.disposeSpeechToTextService(service);
