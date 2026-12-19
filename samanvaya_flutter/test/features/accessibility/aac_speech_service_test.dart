import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/features/accessibility/services/aac_speech_service.dart';

void main() {
  group('MockAacSpeechService', () {
    test('records spoken text and locale, ignores blanks, and stops', () async {
      final service = MockAacSpeechService(autoComplete: false);
      addTearDown(service.dispose);

      await service.speak('   ', locale: 'en');
      expect(service.spokenTexts, isEmpty);

      await service.speak('  Hello there  ', locale: 'en-IN');
      expect(service.spokenTexts, <String>['Hello there']);
      expect(service.spokenLocales, <String?>['en-IN']);
      expect(service.status.value, AacSpeechStatus.speaking);

      await service.stop();
      expect(service.stopCallCount, 1);
      expect(service.status.value, AacSpeechStatus.idle);
    });

    test('reports unavailable and error states cleanly', () async {
      final service = MockAacSpeechService(simulateUnavailable: true);
      addTearDown(service.dispose);

      await service.speak('Help');
      expect(service.status.value, AacSpeechStatus.unavailable);

      service.simulateUnavailable = false;
      service.simulateError = true;
      await service.speak('Help');
      expect(service.status.value, AacSpeechStatus.error);
    });

    test('ignores calls safely after dispose', () async {
      final service = MockAacSpeechService();
      service.dispose();

      await service.speak('After dispose');
      await service.stop();
      expect(service.spokenTexts, isEmpty);
      expect(service.stopCallCount, 0);
    });
  });

  group('CoordinatorAacSpeechService', () {
    test(
      'delegates explicit AAC speech, preempts automatic, stops by owner',
      () async {
        final coordinator = MockSpeechCoordinator(manualCompletion: true);
        final service = CoordinatorAacSpeechService(coordinator: coordinator);
        addTearDown(coordinator.dispose);

        // Start an automatic environmental alert.
        final autoFuture = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.environmental,
            text: 'Heat advisory',
            priority: SpeechPriority.automatic,
          ),
        );

        // Explicit AAC speech preempts automatic playback.
        final aacFuture = service.speak('Need water', locale: 'en-IN');
        expect(await autoFuture, SpeechOutcome.cancelled);
        expect(service.status.value, AacSpeechStatus.speaking);
        expect(
          coordinator.spokenRequests.last.owner,
          SpeechOwner.aacCommunication,
        );
        expect(
          coordinator.spokenRequests.last.priority,
          SpeechPriority.explicit,
        );
        expect(coordinator.spokenRequests.last.locale, 'en-IN');

        await service.stop();
        await aacFuture;
        expect(service.lastOutcome, SpeechOutcome.cancelled);
        expect(
          coordinator.stoppedOwners,
          contains(SpeechOwner.aacCommunication),
        );
        expect(service.status.value, AacSpeechStatus.idle);
      },
    );

    test('dispose stops AAC without disposing shared coordinator', () async {
      final coordinator = MockSpeechCoordinator(manualCompletion: true);
      final service = CoordinatorAacSpeechService(coordinator: coordinator);
      addTearDown(coordinator.dispose);

      final aacFuture = service.speak('Hello');
      expect(service.status.value, AacSpeechStatus.speaking);

      service.dispose();
      await aacFuture;
      expect(coordinator.state.value.isSpeaking, isFalse);

      // Shared coordinator must remain usable after AAC service disposal.
      coordinator.manualCompletion = false;
      final afterOutcome = await coordinator.speak(
        const SpeechRequest(
          owner: SpeechOwner.blindAssistance,
          text: 'Door ahead',
          priority: SpeechPriority.automatic,
        ),
      );
      expect(afterOutcome, SpeechOutcome.completed);
    });

    test(
      'handles null, unavailable, and skippedEmpty outcomes cleanly',
      () async {
        final nullService = CoordinatorAacSpeechService(coordinator: null);
        addTearDown(nullService.dispose);

        await nullService.speak('Help');
        expect(nullService.status.value, AacSpeechStatus.unavailable);
        expect(nullService.lastOutcome, SpeechOutcome.unavailable);

        final coordinator = MockSpeechCoordinator(simulateUnavailable: true);
        final service = CoordinatorAacSpeechService(coordinator: coordinator);
        addTearDown(() {
          service.dispose();
          coordinator.dispose();
        });

        await service.speak('   ');
        expect(service.lastOutcome, SpeechOutcome.skippedEmpty);

        await service.speak('Help');
        expect(service.status.value, AacSpeechStatus.unavailable);
        expect(service.lastOutcome, SpeechOutcome.unavailable);
      },
    );
  });

  group('FlutterTtsAacSpeechService (legacy)', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('degrades gracefully when TTS plugin is missing in tests', () async {
      // ignore: deprecated_member_use_from_same_package
      final service = FlutterTtsAacSpeechService();
      addTearDown(service.dispose);

      await service.speak('Test phrase', locale: 'en');
      expect(
        service.status.value,
        anyOf(AacSpeechStatus.unavailable, AacSpeechStatus.error),
      );
      await service.stop();
    });
  });
}
