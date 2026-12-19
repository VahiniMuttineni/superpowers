// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/config/app_dependencies.dart';
import 'package:samanvaya/core/services/app_shell_contract.dart';
import 'package:samanvaya/core/services/mock_preferences_service.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/preferences_service.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/features/blind_assistance/blind_assistance.dart';

void main() {
  group('CoordinatedAnnouncementService & shared SpeechCoordinator', () {
    test(
      'automatic detection alerts use blindAssistance + automatic priority',
      () async {
        final coordinator = MockSpeechCoordinator();
        final prefs = MockPreferencesService();
        await prefs.load();

        final service = CoordinatedAnnouncementService(
          coordinator: coordinator,
        );
        final alerts = DefaultProximityAlertFeedbackService(
          announcementService: service,
          hapticFeedbackService: MockHapticFeedbackService(),
          preferencesService: prefs,
        );

        await alerts.notify(
          const DetectedItem(
            label: 'Person',
            category: DetectedCategory.person,
            confidence: 0.92,
            relativePosition: RelativePosition.center,
            proximityHint: ProximityLevel.near,
            isSimulated: true,
          ),
        );

        expect(coordinator.spokenRequests.length, 1);
        final req = coordinator.spokenRequests.single;
        expect(req.owner, SpeechOwner.blindAssistance);
        expect(req.priority, SpeechPriority.automatic);
        expect(req.interrupt, isTrue);
        expect(service.lastOutcome.value, SpeechOutcome.completed);

        service.dispose();
        prefs.dispose();
        coordinator.dispose();
      },
    );

    test(
      'explicit OCR read-aloud and repeat alert bypass audioAlertsEnabled',
      () async {
        final coordinator = MockSpeechCoordinator();
        final prefs = MockPreferencesService();
        await prefs.load();
        await prefs.update(
          const UserPreferencesDraft(audioAlertsEnabled: false),
        );

        final camera = MockCameraService(simulatedDelay: Duration.zero);
        final controller = BlindAssistanceController(
          cameraService: camera,
          objectDetectionService: MockObjectDetectionService(),
          ocrService: MockOcrService(),
          announcementService: CoordinatedAnnouncementService(
            coordinator: coordinator,
          ),
          hapticFeedbackService: MockHapticFeedbackService(),
          proximityAlertFeedbackService: DefaultProximityAlertFeedbackService(
            announcementService: CoordinatedAnnouncementService(
              coordinator: coordinator,
            ),
            hapticFeedbackService: MockHapticFeedbackService(),
            preferencesService: prefs,
          ),
          preferencesService: prefs,
          ownsServices: true,
        );

        await controller.initialize();
        // Automatic detection was muted by audioAlertsEnabled = false.
        expect(coordinator.spokenRequests, isEmpty);

        // User-triggered OCR capture + read uses SpeechPriority.explicit.
        await controller.captureAndReadText();
        expect(coordinator.spokenRequests.length, 1);
        expect(
          coordinator.spokenRequests.last.owner,
          SpeechOwner.blindAssistance,
        );
        expect(
          coordinator.spokenRequests.last.priority,
          SpeechPriority.explicit,
        );

        // User-triggered Read Aloud uses SpeechPriority.explicit.
        await controller.readOcrResultAloud();
        expect(coordinator.spokenRequests.length, 2);
        expect(
          coordinator.spokenRequests.last.priority,
          SpeechPriority.explicit,
        );

        // User-triggered Repeat Alert uses SpeechPriority.explicit.
        await controller.repeatLastAlert();
        expect(coordinator.spokenRequests.length, 3);
        expect(
          coordinator.spokenRequests.last.priority,
          SpeechPriority.explicit,
        );

        controller.dispose();
        prefs.dispose();
        coordinator.dispose();
      },
    );

    test(
      'handles skippedBusy, skippedInactiveModule, cancelled, unavailable',
      () async {
        final coordinator = MockSpeechCoordinator(manualCompletion: true);
        final service = CoordinatedAnnouncementService(
          coordinator: coordinator,
        );

        // Active explicit AAC speech blocks automatic Blind Assistance alert.
        final aacFuture = coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Need help',
            priority: SpeechPriority.explicit,
          ),
        );
        final busyOutcome = await service.speakWithPriority(
          'Chair on your left',
          priority: SpeechPriority.automatic,
        );
        expect(busyOutcome, SpeechOutcome.skippedBusy);
        expect(service.lastOutcome.value, SpeechOutcome.skippedBusy);

        // Complete AAC speech, then simulate switching away to Sign Communication.
        coordinator.completeActive();
        await aacFuture;
        await coordinator.onActiveModuleChanged(SpeechOwner.signCommunication);

        final inactiveOutcome = await service.speakWithPriority(
          'Person ahead',
          priority: SpeechPriority.automatic,
        );
        expect(inactiveOutcome, SpeechOutcome.skippedInactiveModule);
        expect(service.lastOutcome.value, SpeechOutcome.skippedInactiveModule);

        // Switch back, start speech, then cancel via stopForOwner.
        await coordinator.onActiveModuleChanged(SpeechOwner.blindAssistance);
        final activeFuture = service.speakWithPriority(
          'Doorway ahead',
          priority: SpeechPriority.automatic,
        );
        await service.stop();
        expect(await activeFuture, SpeechOutcome.cancelled);
        expect(
          coordinator.stoppedOwners,
          contains(SpeechOwner.blindAssistance),
        );

        // Unavailable engine degrades safely without throwing.
        coordinator.simulateUnavailable = true;
        final unavailableOutcome = await service.speakWithPriority(
          'Exit sign',
          priority: SpeechPriority.explicit,
        );
        expect(unavailableOutcome, SpeechOutcome.unavailable);
        expect(service.lastOutcome.value, SpeechOutcome.unavailable);

        service.dispose();
        coordinator.dispose();
      },
    );

    test(
      'dispose stops Blind Assistance speech without disposing coordinator',
      () async {
        final coordinator = MockSpeechCoordinator(manualCompletion: false);
        final camera = MockCameraService(simulatedDelay: Duration.zero);
        final controller = BlindAssistanceController(
          cameraService: camera,
          objectDetectionService: MockObjectDetectionService(),
          ocrService: MockOcrService(),
          announcementService: CoordinatedAnnouncementService(
            coordinator: coordinator,
          ),
          hapticFeedbackService: MockHapticFeedbackService(),
          proximityAlertFeedbackService: DefaultProximityAlertFeedbackService(
            announcementService: CoordinatedAnnouncementService(
              coordinator: coordinator,
            ),
            hapticFeedbackService: MockHapticFeedbackService(),
          ),
          ownsServices: true,
        );

        await controller.initialize();
        controller.dispose();
        await Future<void>.delayed(Duration.zero);

        expect(
          coordinator.stoppedOwners,
          contains(SpeechOwner.blindAssistance),
        );

        // Shared coordinator must remain alive for other modules (e.g., AAC).
        final outcome = await coordinator.speak(
          const SpeechRequest(
            owner: SpeechOwner.aacCommunication,
            text: 'Hello',
            priority: SpeechPriority.explicit,
          ),
        );
        expect(outcome, SpeechOutcome.completed);

        coordinator.dispose();
      },
    );

    testWidgets(
      'BlindAssistanceScreen picks up shared SpeechCoordinator from AppDependenciesScope',
      (tester) async {
        final coordinator = MockSpeechCoordinator();
        final deps = AppDependencies.mock(speechCoordinator: coordinator);
        await deps.preferencesService.load();

        await tester.pumpWidget(
          AppDependenciesScope(
            dependencies: deps,
            child: const MaterialApp(home: BlindAssistanceScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(coordinator.spokenRequests, isNotEmpty);
        expect(
          coordinator.spokenRequests.first.owner,
          SpeechOwner.blindAssistance,
        );
        expect(
          coordinator.spokenRequests.first.priority,
          SpeechPriority.automatic,
        );

        // Unmounting screen stops Blind Assistance speech without disposing deps.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(
          coordinator.stoppedOwners,
          contains(SpeechOwner.blindAssistance),
        );

        deps.dispose();
      },
    );
  });
}
