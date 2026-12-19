import 'mock_speech_to_text_service.dart';
import 'speech_to_text_service.dart';

SpeechToTextService createDefaultSpeechToTextService() =>
    MockSpeechToTextService();

void disposeSpeechToTextService(SpeechToTextService service) {
  if (service is MockSpeechToTextService) {
    service.dispose();
  }
}
