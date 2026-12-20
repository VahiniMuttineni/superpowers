import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/mock_speech_coordinator.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/features/sign_communication/sign_communication.dart';
import 'package:samanvaya/features/sign_communication/widgets/live_captions_panel.dart';

class _ControlledSpeechToTextService implements SpeechToTextService {
  final ValueNotifier<bool> _isListening = ValueNotifier<bool>(false);
  StreamController<CaptionSegment>? _controller;

  @override
  ValueListenable<bool> get isListening => _isListening;

  @override
  Future<void> initialize({String? locale}) async {}

  @override
  Stream<CaptionSegment> startListening({String? locale}) {
    _controller?.close();
    final controller = StreamController<CaptionSegment>();
    _controller = controller;
    _isListening.value = true;
    return controller.stream;
  }

  void emit(String text, {required bool isFinal}) {
    final c = _controller;
    if (c == null || c.isClosed) {
      return;
    }
    c.add(
      CaptionSegment(
        text: text,
        isFinal: isFinal,
        locale: 'en',
        timestamp: DateTime(2026, 12, 19, 22, 45),
      ),
    );
  }

  @override
  Future<void> stopListening() async {
    _isListening.value = false;
    final c = _controller;
    _controller = null;
    if (c != null && !c.isClosed) {
      unawaited(c.close());
    }
  }

  void dispose() {
    _controller?.close();
    _isListening.dispose();
  }
}

void main() {
  group('Live Captions honest mock & stream behavior', () {
    testWidgets(
      'opens completely empty, omits Session Brief, and never fabricates captions on default mock',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: SignCommunicationScreen(
              initialMode: SignCommunicationMode.liveCaptions,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Real-Time Captions'), findsOneWidget);
        expect(find.text('Typed Reply (Text-to-Speech)'), findsOneWidget);
        expect(find.text('Ephemeral · Not Saved'), findsOneWidget);
        expect(find.text('Mock Mode · Idle'), findsOneWidget);
        expect(
          find.text('Your captions will appear here when you start listening.'),
          findsOneWidget,
        );
        expect(find.text('SESSION BRIEF'), findsNothing);
        expect(find.text('Ephemeral Caption Studio'), findsNothing);
        expect(
          find.textContaining('Namaste, how can I help you today?'),
          findsNothing,
        );
        expect(
          find.textContaining('Please wait here, the doctor is arriving.'),
          findsNothing,
        );

        await tester.tap(find.text('Start Listening'));
        await tester.pumpAndSettle();

        // Still zero fabricated sentences; honest unavailable status shown.
        expect(
          find.textContaining('Namaste, how can I help you today?'),
          findsNothing,
        );
        expect(
          find.textContaining('Please wait here, the doctor is arriving.'),
          findsNothing,
        );
        expect(find.text('Unavailable'), findsOneWidget);
        expect(
          find.textContaining('Live speech-to-text is not connected yet'),
          findsOneWidget,
        );
        expect(find.text('Start Listening'), findsOneWidget);
        expect(find.text('Stop Listening'), findsNothing);
      },
    );

    test(
      'explicit empty mock script listens cleanly without fabricating text',
      () async {
        final stt = MockSpeechToTextService(sampleScript: const []);
        final tts = MockCommunicationTtsService();
        final controller = CaptionsController(
          speechToTextService: stt,
          ttsService: tts,
        );

        await controller.startListening();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(controller.isListening, isTrue);
        expect(controller.hasCaptions, isFalse);

        await controller.stopListening();
        expect(controller.isListening, isFalse);
        expect(controller.hasCaptions, isFalse);

        controller.dispose();
        stt.dispose();
        tts.dispose();
      },
    );

    testWidgets(
      'streams real events, stops updates on Stop Listening, clears cleanly, and resets on reopen',
      (tester) async {
        final stt = _ControlledSpeechToTextService();
        final coordinator = MockSpeechCoordinator(manualCompletion: true);
        final tts = CoordinatedCommunicationTtsService(
          speechCoordinator: coordinator,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: SignCommunicationScreen(
              initialMode: SignCommunicationMode.liveCaptions,
              speechToTextService: stt,
              ttsService: tts,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Start Listening'));
        await tester.pumpAndSettle();
        expect(find.text('Stop Listening'), findsOneWidget);
        expect(find.text('Listening'), findsOneWidget);

        stt.emit('Hello,', isFinal: false);
        await tester.pump();
        await tester.pump();
        expect(find.text('Interim'), findsOneWidget);
        expect(find.text('Hello,'), findsOneWidget);

        stt.emit('Hello, welcome.', isFinal: true);
        await tester.pump();
        await tester.pump();
        expect(find.text('Interim'), findsNothing);
        expect(find.text('Hello, welcome.'), findsOneWidget);

        await tester.ensureVisible(find.text('Stop Listening'));
        await tester.tap(find.text('Stop Listening'));
        await tester.pumpAndSettle();
        expect(find.text('Start Listening'), findsOneWidget);

        // Post-stop emission must not appear.
        stt.emit('Should not appear', isFinal: true);
        await tester.pump();
        await tester.pump();
        expect(find.text('Should not appear'), findsNothing);

        // Clear empties transcript completely.
        final captionsClear = find.descendant(
          of: find.byType(LiveCaptionsPanel),
          matching: find.text('Clear'),
        );
        await tester.ensureVisible(captionsClear);
        await tester.tap(captionsClear);
        await tester.pumpAndSettle();
        expect(find.text('Hello, welcome.'), findsNothing);
        expect(
          find.text('Your captions will appear here when you start listening.'),
          findsOneWidget,
        );

        // Speak Reply & Stop Audio show live speaking indicator and honor coordinator ownership.
        final replyField = find.descendant(
          of: find.byType(LiveCaptionsPanel),
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(replyField);
        await tester.enterText(replyField, 'I understand.');
        await tester.pump();
        await tester.ensureVisible(find.text('Speak Reply'));
        await tester.tap(find.text('Speak Reply'));
        await tester.pump();
        expect(find.text('Speaking'), findsOneWidget);
        expect(find.text('Speaking...'), findsOneWidget);
        expect(
          coordinator.state.value.activeOwner,
          SpeechOwner.signCommunication,
        );

        await tester.ensureVisible(find.text('Stop Audio'));
        await tester.tap(find.text('Stop Audio'));
        await tester.pumpAndSettle();
        expect(find.text('Audio Ready'), findsOneWidget);
        expect(
          coordinator.stoppedOwners,
          contains(SpeechOwner.signCommunication),
        );

        // Reopening the screen starts completely empty (no old transcript retained).
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          MaterialApp(
            home: SignCommunicationScreen(
              initialMode: SignCommunicationMode.liveCaptions,
              speechToTextService: stt,
              ttsService: tts,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Hello, welcome.'), findsNothing);
        expect(
          find.text('Your captions will appear here when you start listening.'),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        stt.dispose();
        tts.dispose();
        coordinator.dispose();
      },
    );

    testWidgets(
      'renders cleanly on desktop and mobile in high-contrast at textScale 1.5',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final size in const [Size(1280, 900), Size(360, 780)]) {
          tester.view.physicalSize = size;
          await tester.pumpWidget(
            const MaterialApp(
              home: SignCommunicationScreen(
                initialMode: SignCommunicationMode.liveCaptions,
                config: SignCommunicationConfig(
                  highContrast: true,
                  reduceMotion: true,
                  textScale: 1.5,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Real-Time Captions'), findsOneWidget);
          expect(find.text('Typed Reply (Text-to-Speech)'), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        }
      },
    );
  });
}
