import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

void main() {
  group('CaptionsController', () {
    test(
      'streams interim and final segments and keeps buffer ephemeral',
      () async {
        final stt = MockSpeechToTextService(
          stepDelay: Duration.zero,
          sampleScript: const [
            (text: 'Namaste', isFinal: false),
            (text: 'Namaste, water please.', isFinal: true),
            (text: 'Thank you.', isFinal: true),
            (text: 'Doctor is here.', isFinal: true),
          ],
        );
        final tts = MockCommunicationTtsService();
        final controller = CaptionsController(
          speechToTextService: stt,
          ttsService: tts,
          maxRetainedSegments: 2,
        );

        await controller.startListening();
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(controller.statusInfo.status, SignFeatureStatus.success);
        expect(controller.finalSegments.length, 2);
        expect(controller.finalSegments.map((s) => s.text).toList(), [
          'Thank you.',
          'Doctor is here.',
        ]);
        expect(controller.activeInterimSegment, isNull);

        controller.clearCaptions();
        expect(controller.hasCaptions, isFalse);
        expect(controller.finalSegments, isEmpty);

        controller.dispose();
        stt.dispose();
        tts.dispose();
      },
    );

    test('surfaces unavailable when captionsEnabled is false', () async {
      final stt = MockSpeechToTextService(stepDelay: Duration.zero);
      final tts = MockCommunicationTtsService();
      final controller = CaptionsController(
        speechToTextService: stt,
        ttsService: tts,
        config: const SignCommunicationConfig(captionsEnabled: false),
      );

      await controller.startListening();

      expect(controller.statusInfo.status, SignFeatureStatus.unavailable);
      expect(controller.isListening, isFalse);

      controller.dispose();
      stt.dispose();
      tts.dispose();
    });

    test(
      'maps microphone error to error state and speaks non-blank reply',
      () async {
        final stt = MockSpeechToTextService(simulateError: true);
        final tts = MockCommunicationTtsService();
        final controller = CaptionsController(
          speechToTextService: stt,
          ttsService: tts,
          config: const SignCommunicationConfig(
            preferredLanguage: 'en',
            voiceLocale: 'en-IN',
          ),
        );

        await controller.startListening();
        expect(controller.statusInfo.status, SignFeatureStatus.error);
        expect(controller.statusInfo.canRetry, isTrue);

        await controller.speakTypedMessage('   ');
        expect(tts.spokenUtterances, isEmpty);

        await controller.speakTypedMessage('Please wait');
        expect(tts.lastSpokenText, 'Please wait');
        expect(tts.lastLocale, 'en-IN');

        controller.dispose();
        stt.dispose();
        tts.dispose();
      },
    );
  });

  group('SignToSpeechController', () {
    test(
      'never speaks or translates low-confidence or unsupported gestures',
      () async {
        final now = DateTime(2026, 12, 19, 15, 20);
        final recognition = MockSignRecognitionService(
          stepDelay: Duration.zero,
          sampleSequence: [
            SignRecognitionResult(
              gloss: 'NAMASTE',
              text: 'Namaste',
              confidence: 0.92,
              isSupported: true,
              timestamp: now,
            ),
            SignRecognitionResult(
              gloss: 'HELP',
              text: 'I need help',
              confidence: 0.40,
              isSupported: true,
              timestamp: now,
            ),
            SignRecognitionResult(
              gloss: 'UNKNOWN_SIGN',
              text: 'Fabricated text should be cleared',
              confidence: 0.95,
              isSupported: false,
              timestamp: now,
            ),
          ],
        );
        final tts = MockCommunicationTtsService();
        final controller = SignToSpeechController(
          signRecognitionService: recognition,
          ttsService: tts,
          config: const SignCommunicationConfig(audioAlertsEnabled: true),
        );

        await controller.startRecognition();
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(tts.spokenUtterances.length, 1);
        expect(tts.spokenUtterances.single.text, 'Namaste');

        // Latest emitted result was unsupported, so speakLatestRecognized is a no-op.
        expect(controller.latestResult?.isSupported, isFalse);
        expect(controller.latestResult?.text, isEmpty);
        await controller.speakLatestRecognized();
        expect(tts.spokenUtterances.length, 1);

        controller.dispose();
        await recognition.dispose();
        tts.dispose();
      },
    );

    test('reports unavailable when camera hardware is missing', () async {
      final recognition = MockSignRecognitionService(simulateUnavailable: true);
      final tts = MockCommunicationTtsService();
      final controller = SignToSpeechController(
        signRecognitionService: recognition,
        ttsService: tts,
      );

      await controller.startRecognition();
      expect(controller.statusInfo.status, SignFeatureStatus.unavailable);
      expect(controller.isRecognizing, isFalse);

      controller.dispose();
      await recognition.dispose();
      tts.dispose();
    });
  });

  group('MockSignAvatarService & TextToSignController', () {
    test(
      'plays supported and unsupported tokens with pause, resume, and stop',
      () async {
        final avatar = MockSignAvatarService(
          stepDurationOverride: const Duration(milliseconds: 40),
        );
        final controller = TextToSignController(
          textToSignService: const MockTextToSignService(),
          signAvatarService: avatar,
        );

        await controller.initialize();
        expect(
          avatar.playbackState.value.status,
          SignAvatarPlaybackStatus.idle,
        );

        final playFuture = controller.convertAndPlay('Namaste appointment');
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(
          avatar.playbackState.value.status,
          SignAvatarPlaybackStatus.playing,
        );
        expect(avatar.playbackState.value.activeToken?.gloss, 'NAMASTE');

        await avatar.pause();
        expect(
          avatar.playbackState.value.status,
          SignAvatarPlaybackStatus.paused,
        );

        await avatar.resume();
        expect(
          avatar.playbackState.value.status,
          SignAvatarPlaybackStatus.playing,
        );

        await playFuture;
        expect(
          avatar.playbackState.value.status,
          SignAvatarPlaybackStatus.completed,
        );
        expect(controller.latestUnsupportedToken?.gloss, 'APPOINTMENT');

        await avatar.stop();
        expect(
          avatar.playbackState.value.status,
          SignAvatarPlaybackStatus.idle,
        );

        controller.dispose();
        await avatar.dispose();
      },
    );
  });
}
