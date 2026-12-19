// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/features/environmental/models/location_models.dart';
import 'package:samanvaya/features/environmental/providers/environmental_controller.dart';
import 'package:samanvaya/features/environmental/screens/environmental_screen.dart';
import 'package:samanvaya/features/environmental/services/location_service.dart';
import 'package:samanvaya/features/environmental/services/motion_sensor_service.dart';
import 'package:samanvaya/features/environmental/services/weather_service.dart';

void main() {
  Widget wrap(
    Widget child, {
    bool highContrast = false,
    bool sensoryFriendlyMode = false,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: AppTheme.build(
        highContrast: highContrast,
        sensoryFriendlyMode: sensoryFriendlyMode,
        textScale: textScale,
      ),
      home: Builder(
        builder: (context) => AppTheme.applyAccessibilityMediaQuery(
          context: context,
          textScale: textScale,
          reduceMotion: false,
          child: child,
        ),
      ),
    );
  }

  group('EnvironmentalScreen', () {
    testWidgets('renders mild weather success state and mock demo switcher', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const EnvironmentalScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Environmental'), findsOneWidget);
      expect(find.text('25.0 °C'), findsOneWidget);
      expect(find.text('Partly cloudy and mild'), findsOneWidget);
      expect(
        find.text('No active environmental advisories right now.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Mock demo scenarios'));
      await tester.pumpAndSettle();

      final extremeHeatChip = find.widgetWithText(ChoiceChip, 'Extreme heat');
      await tester.ensureVisible(extremeHeatChip);
      await tester.pumpAndSettle();
      await tester.tap(extremeHeatChip);
      await tester.pumpAndSettle();

      expect(find.text('41.5 °C'), findsOneWidget);
      expect(find.text('Warning · Extreme heat warning'), findsOneWidget);
    });

    testWidgets('renders error state with retry recovering to success', (
      tester,
    ) async {
      final weather = MockWeatherService(
        scenario: MockWeatherScenario.networkError,
      );
      final controller = EnvironmentalController(
        locationService: MockLocationService(),
        weatherService: weather,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        wrap(
          EnvironmentalScreen(
            controller: controller,
            showMockControls: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Unable to load environmental info'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      weather.scenario = MockWeatherScenario.pleasant;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('25.0 °C'), findsOneWidget);
    });

    testWidgets('renders unavailable state when location service is off', (
      tester,
    ) async {
      final controller = EnvironmentalController(
        locationService: MockLocationService(
          permissionState: LocationPermissionState.serviceDisabled,
        ),
        weatherService: MockWeatherService(),
        motionSensorService: MockMotionSensorService(available: false),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        wrap(
          EnvironmentalScreen(
            controller: controller,
            showMockControls: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Environmental data unavailable'), findsOneWidget);
      expect(find.text('Motion sensor unavailable'), findsOneWidget);
    });

    testWidgets('shows stale cache chip and respects visualAlertsEnabled', (
      tester,
    ) async {
      final controller = EnvironmentalController(
        locationService: MockLocationService(),
        weatherService: MockWeatherService(
          scenario: MockWeatherScenario.staleCache,
        ),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        wrap(
          EnvironmentalScreen(
            controller: controller,
            showMockControls: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cached / stale'), findsOneWidget);
      expect(find.text('Info · Showing cached weather'), findsOneWidget);

      controller.updateAlertPreferences(visualAlertsEnabled: false);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Visual alerts are currently turned off in your alert settings.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders cleanly at phone width with textScale 2.0', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        wrap(
          const EnvironmentalScreen(),
          highContrast: true,
          textScale: 2.0,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
