// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/features/accessibility/providers/visual_schedule_controller.dart';
import 'package:samanvaya/features/accessibility/screens/visual_schedule_screen.dart';
import 'package:samanvaya/features/accessibility/services/visual_schedule_service.dart';

void main() {
  Widget wrap(
    Widget child, {
    bool highContrast = false,
    bool reduceMotion = false,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: AppTheme.build(
        highContrast: highContrast,
        reduceMotion: reduceMotion,
        textScale: textScale,
      ),
      home: Builder(
        builder: (context) => AppTheme.applyAccessibilityMediaQuery(
          context: context,
          textScale: textScale,
          reduceMotion: reduceMotion,
          child: child,
        ),
      ),
    );
  }

  group('VisualScheduleScreen', () {
    testWidgets('shows loading state before entries arrive', (tester) async {
      final service = MockVisualScheduleService(
        delay: const Duration(milliseconds: 50),
      );
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      await tester.pumpWidget(
        wrap(VisualScheduleScreen(controller: controller)),
      );
      expect(find.text('Loading visual schedule…'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 60));
      await tester.pumpAndSettle();
      expect(find.text('1 of 4 completed'), findsOneWidget);
    });

    testWidgets('renders empty state cleanly', (tester) async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.empty,
      );
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      await tester.pumpWidget(
        wrap(VisualScheduleScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('No schedule items yet'), findsOneWidget);
      expect(find.text('Add first item'), findsOneWidget);
    });

    testWidgets('renders error state and recovers on retry', (tester) async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.error,
      );
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      await tester.pumpWidget(
        wrap(VisualScheduleScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not load visual schedule'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      service.scenario = MockVisualScheduleScenario.populated;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Morning check-in and hydration'), findsOneWidget);
    });

    testWidgets('renders unavailable state cleanly', (tester) async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.unavailable,
      );
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      await tester.pumpWidget(
        wrap(VisualScheduleScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Visual schedule unavailable'), findsOneWidget);
    });

    testWidgets('supports add, edit, complete toggle, and delete flows', (
      tester,
    ) async {
      final service = MockVisualScheduleService(
        scenario: MockVisualScheduleScenario.empty,
      );
      final controller = VisualScheduleController(service: service);
      addTearDown(() {
        controller.dispose();
        service.dispose();
      });

      await tester.pumpWidget(
        wrap(VisualScheduleScreen(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Add
      await tester.tap(find.text('Add first item'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('schedule_title_field')),
        'Drink water',
      );
      await tester.enterText(
        find.byKey(const Key('schedule_time_field')),
        '10:00 AM',
      );
      await tester.tap(find.byKey(const Key('schedule_save_button')));
      await tester.pumpAndSettle();

      expect(find.text('Drink water'), findsOneWidget);
      expect(find.text('0 of 1 completed'), findsOneWidget);

      // Toggle complete
      await tester.tap(find.text('Complete'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 1 completed'), findsOneWidget);

      // Edit
      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('schedule_title_field')),
        'Drink warm water',
      );
      await tester.tap(find.byKey(const Key('schedule_save_button')));
      await tester.pumpAndSettle();
      expect(find.text('Drink warm water'), findsOneWidget);

      // Delete
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_schedule_button')));
      await tester.pumpAndSettle();
      expect(find.text('No schedule items yet'), findsOneWidget);
    });

    testWidgets(
      'renders cleanly at 360px with highContrast and textScale 2.0',
      (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          wrap(
            const VisualScheduleScreen(useLocalPersistence: false),
            highContrast: true,
            reduceMotion: true,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(LinearProgressIndicator), findsNothing);
      },
    );
  });
}
