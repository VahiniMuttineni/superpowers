// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/features/blind_assistance/blind_assistance.dart';

void main() {
  Future<BlindAssistanceController> pumpScreen(
    WidgetTester tester, {
    double textScale = 1.0,
    Brightness brightness = Brightness.light,
  }) async {
    final camera = MockCameraService(simulatedDelay: Duration.zero);
    final tts = MockAnnouncementService();
    final controller = BlindAssistanceController(
      cameraService: camera,
      objectDetectionService: MockObjectDetectionService(),
      ocrService: MockOcrService(),
      announcementService: tts,
      hapticFeedbackService: MockHapticFeedbackService(),
      proximityAlertFeedbackService: DefaultProximityAlertFeedbackService(
        announcementService: tts,
        hapticFeedbackService: MockHapticFeedbackService(),
      ),
      ownsServices: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.blue,
            brightness: brightness,
          ),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child ?? const SizedBox.shrink(),
        ),
        home: BlindAssistanceScreen(controller: controller),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets('renders demo mode label, detections and disclaimer cleanly', (
    tester,
  ) async {
    final controller = await pumpScreen(tester);

    expect(find.text('Blind & Visual Assistance'), findsOneWidget);
    expect(find.textContaining('DEMO MODE'), findsOneWidget);
    expect(find.textContaining('SIMULATED PREVIEW'), findsOneWidget);
    expect(find.textContaining('approximate heuristics only'), findsOneWidget);
    expect(find.text('Person'), findsOneWidget);
    expect(find.text('CENTER'), findsWidgets);

    controller.dispose();
  });

  testWidgets('switches to Read Text (OCR) and displays simulated text', (
    tester,
  ) async {
    final controller = await pumpScreen(tester);

    await tester.tap(find.text('Read Text'));
    await tester.pumpAndSettle();
    final ocrButton = find.text('Read Text (OCR)');
    await tester.scrollUntilVisible(ocrButton, 200);
    await tester.tap(ocrButton);
    await tester.pumpAndSettle();

    expect(find.text('Recognized Text (OCR)'), findsOneWidget);
    expect(find.textContaining('EXIT'), findsOneWidget);
    expect(find.text('Read Aloud'), findsOneWidget);

    controller.dispose();
  });

  testWidgets('supports loading, error and unavailable preview states', (
    tester,
  ) async {
    final controller = await pumpScreen(tester);

    controller.previewLoadState(FeatureLoadState.loading);
    await tester.pump();
    expect(find.text('Starting Blind & Visual Assistance'), findsOneWidget);

    controller.previewLoadState(FeatureLoadState.error);
    await tester.pump();
    expect(find.text('Camera Unavailable'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    controller.previewLoadState(FeatureLoadState.unavailable);
    await tester.pump();
    expect(find.text('Hardware / Plugin Pending'), findsOneWidget);

    controller.dispose();
  });

  testWidgets('does not overflow at 2.0x text scale in dark/high-contrast', (
    tester,
  ) async {
    final controller = await pumpScreen(
      tester,
      textScale: 2.0,
      brightness: Brightness.dark,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Blind & Visual Assistance'), findsOneWidget);

    controller.dispose();
  });
}
