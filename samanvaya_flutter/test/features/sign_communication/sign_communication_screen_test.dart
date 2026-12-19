// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';

void main() {
  group('SignCommunicationScreen', () {
    testWidgets('renders and navigates across all three modes with mocks', (
      tester,
    ) async {
      final stt = MockSpeechToTextService(
        stepDelay: Duration.zero,
        sampleScript: const [(text: 'Namaste, how are you?', isFinal: true)],
      );
      final tts = MockCommunicationTtsService();
      final recognition = MockSignRecognitionService(stepDelay: Duration.zero);
      final avatar = MockSignAvatarService(stepDurationOverride: Duration.zero);

      await tester.pumpWidget(
        MaterialApp(
          home: SignCommunicationScreen(
            speechToTextService: stt,
            ttsService: tts,
            signRecognitionService: recognition,
            textToSignService: const MockTextToSignService(),
            signAvatarService: avatar,
          ),
        ),
      );

      // Mode 1: Live Captions
      expect(find.text('Deaf & Sign Communication'), findsOneWidget);
      expect(find.text('Start Listening'), findsOneWidget);
      await tester.tap(find.text('Start Listening'));
      await tester.pumpAndSettle();
      expect(find.text('Namaste, how are you?'), findsOneWidget);

      // Mode 2: Text-to-Sign
      await tester.tap(find.text('Text-to-Sign'));
      await tester.pumpAndSettle();
      expect(find.text('Text-to-ISL Sign Demo'), findsOneWidget);
      await tester.ensureVisible(find.text('Hello appointment'));
      await tester.tap(find.text('Hello appointment'));
      await tester.pumpAndSettle();
      expect(find.text('NAMASTE'), findsOneWidget);
      expect(find.text('APPOINTMENT (Fallback)'), findsOneWidget);

      // Mode 3: Sign-to-Speech
      await tester.tap(find.text('Sign-to-Speech'));
      await tester.pumpAndSettle();
      expect(
        find.text('Limited ISL Gesture Recognition (Mock Camera)'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Start Recognition'));
      await tester.tap(find.text('Start Recognition'));
      await tester.pumpAndSettle();
      expect(find.text('Recognized ISL Sign: THANK_YOU'), findsOneWidget);
      expect(tts.spokenUtterances, isNotEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      stt.dispose();
      tts.dispose();
      await recognition.dispose();
      await avatar.dispose();
    });

    testWidgets('adapts cleanly to narrow phone and wide web viewports', (
      tester,
    ) async {
      final configNotifier = ValueNotifier<SignCommunicationConfig>(
        const SignCommunicationConfig(
          highContrast: true,
          reduceMotion: true,
          textScale: 1.3,
          sensoryFriendlyMode: true,
        ),
      );

      // Narrow phone viewport
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: SignCommunicationScreen(
            initialMode: SignCommunicationMode.textToSign,
            configListenable: configNotifier,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reduced Motion'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Wide web preview viewport
      tester.view.physicalSize = const Size(1200, 800);
      await tester.pumpAndSettle();
      expect(find.text('Text-to-ISL Sign Demo'), findsOneWidget);
      expect(tester.takeException(), isNull);

      configNotifier.dispose();
    });
  });
}
