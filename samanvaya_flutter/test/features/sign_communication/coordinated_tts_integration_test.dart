// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/services/app_shell_contract.dart';
import 'package:samanvaya/core/services/mock_preferences_service.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

void main() {
  group('CoordinatedCommunicationTtsService (SpeechCoordinator)', () {
    test(
      'speaks under SpeechOwner.signCommunication with explicit priority and resolved locale',
      () async {
        final coordinator = MockSpeechCoordinator(defaultLocale: 'en');
        final tts = CoordinatedCommunicationTtsService(
          speechCoordinator: coordinator,
          defaultLocale: 'en',
        );

        await tts.speak('   ');
        expect(coordinator.spokenRequests, isEmpty);

        await tts.speak('Hello doctor', locale: 'en-IN');
        expect(coordinator.spokenRequests.length, 1);
        final recorded = coordinator.spokenRequests.single;
        expect(recorded.owner, SpeechOwner.signCommunication);
        expect(recorded.priority, SpeechPriority.explicit);
        expect(recorded.text, 'Hello doctor');
        expect(recorded.locale, 'en-IN');

        // Default locale preserved when locale is null/blank.
        await tts.speak('Thank you', locale: '  ');
        expect(coordinator.spokenRequests.last.locale, 'en');

        tts.dispose();
        coordinator.dispose();
      },
    );

    test(
      'preempts automatic blind alerts, blocks automatic interruption, and stops only its own owner',
      () async {
        final coordinator = MockSpeechCoordinator(manualCompletion: true);
        final tts = CoordinatedCommunicationTtsService(
          speechCoordinator: coordinator,
        );

        // Blind assistance automatic announcement starts first.
        final blindFuture = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.blindAssistance,
            text: 'Chair ahead',
            priority: SpeechPriority.automatic,
          ),
        );
        expect(
          coordinator.state.value.activeOwner,
          SpeechOwner.blindAssistance,
        );

        // Member 3 explicit speech preempts the automatic announcement.
        final m3Future = tts.speak('Water please');
        expect(await blindFuture, SpeechOutcome.cancelled);
        expect(
          coordinator.state.value.activeOwner,
          SpeechOwner.signCommunication,
        );
        expect(coordinator.state.value.activeText, 'Water please');

        // Automatic blind alert must not interrupt active Member 3 speech.
        final automaticDuringM3 = await coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.blindAssistance,
            text: 'Door nearby',
            priority: SpeechPriority.automatic,
            interrupt: true,
          ),
        );
        expect(automaticDuringM3, SpeechOutcome.skippedBusy);
        expect(
          coordinator.state.value.activeOwner,
          SpeechOwner.signCommunication,
        );

        // Stop releases Member 3 playback cleanly.
        await tts.stop();
        await m3Future;
        expect(
          coordinator.stoppedOwners,
          contains(SpeechOwner.signCommunication),
        );
        expect(coordinator.state.value.isSpeaking, isFalse);

        // Now AAC communication owns playback; Member 3 stop must not kill AAC!
        final aacFuture = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'I need help',
            priority: SpeechPriority.explicit,
          ),
        );
        await tts.stop();
        expect(
          coordinator.state.value.activeOwner,
          SpeechOwner.aacCommunication,
        );
        coordinator.completeActive();
        expect(await aacFuture, SpeechOutcome.completed);

        tts.dispose();
        coordinator.dispose();
      },
    );

    test(
      'surfaces coordinator unavailable errors into CaptionsController and SignToSpeechController',
      () async {
        final coordinator = MockSpeechCoordinator(simulateUnavailable: true);
        final tts = CoordinatedCommunicationTtsService(
          speechCoordinator: coordinator,
        );
        final stt = MockSpeechToTextService();
        final captionsController = CaptionsController(
          speechToTextService: stt,
          ttsService: tts,
        );

        await captionsController.speakTypedMessage('Help please');
        expect(
          captionsController.statusInfo.status,
          SignFeatureStatus.unavailable,
        );
        expect(captionsController.statusInfo.message, contains('unavailable'));

        final recognition = MockSignRecognitionService(
          stepDelay: Duration.zero,
          sampleSequence: [
            SignRecognitionResult(
              gloss: 'HELP',
              text: 'I need help',
              confidence: 0.95,
              isSupported: true,
              timestamp: DateTime(2026, 12, 19),
            ),
          ],
        );
        final signController = SignToSpeechController(
          signRecognitionService: recognition,
          ttsService: tts,
        );
        await signController.startRecognition();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(signController.statusInfo.status, SignFeatureStatus.unavailable);

        captionsController.dispose();
        signController.dispose();
        stt.dispose();
        await recognition.dispose();
        tts.dispose();
        coordinator.dispose();
      },
    );

    test(
      'disposing controllers releases SpeechOwner.signCommunication playback',
      () async {
        final coordinator = MockSpeechCoordinator(manualCompletion: true);
        final tts = CoordinatedCommunicationTtsService(
          speechCoordinator: coordinator,
        );
        final stt = MockSpeechToTextService();
        final controller = CaptionsController(
          speechToTextService: stt,
          ttsService: tts,
        );

        final speakFuture = controller.speakTypedMessage('Hello');
        expect(
          coordinator.state.value.activeOwner,
          SpeechOwner.signCommunication,
        );

        controller.dispose();
        await speakFuture;
        expect(coordinator.state.value.isSpeaking, isFalse);
        expect(
          coordinator.stoppedOwners,
          contains(SpeechOwner.signCommunication),
        );

        stt.dispose();
        tts.dispose();
        coordinator.dispose();
      },
    );
  });

  group('SignCommunicationScreen AppDependenciesScope integration', () {
    testWidgets(
      'binds SpeechCoordinator and PreferencesService from AppDependenciesScope cleanly',
      (tester) async {
        final coordinator = MockSpeechCoordinator(manualCompletion: true);
        final deps = AppDependencies.mock(
          initialPreferences: const UserPreferencesDraft(
            preferredLanguage: 'en',
            voiceLocale: 'en-IN',
            reduceMotion: true,
          ),
          speechCoordinator: coordinator,
        );
        final recognition = MockSignRecognitionService(
          stepDelay: Duration.zero,
          sampleSequence: [
            SignRecognitionResult(
              gloss: 'THANK_YOU',
              text: 'Thank you',
              confidence: 0.96,
              isSupported: true,
              timestamp: DateTime(2026, 12, 19),
            ),
          ],
        );

        await tester.pumpWidget(
          AppDependenciesScope(
            dependencies: deps,
            child: MaterialApp(
              home: SignCommunicationScreen(
                initialMode: SignCommunicationMode.signToSpeech,
                signRecognitionService: recognition,
              ),
            ),
          ),
        );

        expect(find.text('ISL · Coordinated'), findsOneWidget);

        await tester.tap(find.text('Start Recognition'));
        await tester.pumpAndSettle();

        expect(coordinator.spokenRequests, isNotEmpty);
        expect(
          coordinator.spokenRequests.first.owner,
          SpeechOwner.signCommunication,
        );
        expect(
          coordinator.spokenRequests.first.priority,
          SpeechPriority.explicit,
        );
        expect(coordinator.spokenRequests.first.locale, 'en-IN');

        // Unmounting the screen releases SpeechOwner.signCommunication playback.
        await tester.pumpWidget(const SizedBox.shrink());
        expect(
          coordinator.stoppedOwners,
          contains(SpeechOwner.signCommunication),
        );
        expect(coordinator.state.value.isSpeaking, isFalse);

        // Live preference update check cleanly works without assertion failures.
        await (deps.preferencesService as MockPreferencesService).update(
          const UserPreferencesDraft(
            preferredLanguage: 'en',
            voiceLocale: 'en-GB',
            captionsEnabled: false,
          ),
        );

        await recognition.dispose();
        deps.dispose();
      },
    );
  });
}
