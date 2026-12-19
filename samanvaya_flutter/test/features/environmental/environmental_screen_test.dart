import 'dart:async';
import 'dart:convert';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/core/services/speech_coordinator.dart';
import 'package:samanvaya/features/environmental/models/location_models.dart';
import 'package:samanvaya/features/environmental/providers/environmental_controller.dart';
import 'package:samanvaya/features/environmental/screens/environmental_screen.dart';
import 'package:samanvaya/features/environmental/services/geolocator_location_service.dart';
import 'package:samanvaya/features/environmental/services/location_service.dart';
import 'package:samanvaya/features/environmental/services/motion_sensor_service.dart';
import 'package:samanvaya/features/environmental/services/open_meteo_weather_service.dart';
import 'package:samanvaya/features/environmental/services/weather_service.dart';

class _SettingsMockLocationService extends MockLocationService
    implements LocationSettingsCapable {
  _SettingsMockLocationService({required super.permissionState});

  int locationSettingsCalls = 0;
  int appSettingsCalls = 0;

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsCalls++;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsCalls++;
    return true;
  }
}

class _FakeSpeechCoordinator implements SpeechCoordinator {
  final ValueNotifier<SpeechPlaybackState> _state =
      ValueNotifier<SpeechPlaybackState>(SpeechPlaybackState.idle);
  final List<SpeechRequest> spoken = <SpeechRequest>[];
  final List<SpeechOwner> stoppedOwners = <SpeechOwner>[];
  Completer<SpeechOutcome>? pendingOutcome;

  @override
  ValueListenable<SpeechPlaybackState> get state => _state;

  @override
  Future<SpeechOutcome> speak(SpeechRequest request) async {
    spoken.add(request);
    _state.value = SpeechPlaybackState(
      isSpeaking: true,
      activeOwner: request.owner,
      activePriority: request.priority,
      activeText: request.text,
    );
    final outcome = pendingOutcome != null
        ? await pendingOutcome!.future
        : SpeechOutcome.completed;
    _state.value = SpeechPlaybackState.idle;
    return outcome;
  }

  @override
  Future<void> stopForOwner(SpeechOwner owner) async {
    stoppedOwners.add(owner);
    if (pendingOutcome != null && !pendingOutcome!.isCompleted) {
      pendingOutcome!.complete(SpeechOutcome.cancelled);
    }
    _state.value = SpeechPlaybackState.idle;
  }

  @override
  Future<void> stopAll() async => stopForOwner(SpeechOwner.environmental);

  @override
  Future<void> onActiveModuleChanged(SpeechOwner? activeOwner) async {}

  @override
  void dispose() {
    _state.dispose();
  }
}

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

      final demoTile = find.text('Mock demo scenarios');
      await tester.ensureVisible(demoTile);
      await tester.tap(demoTile);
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

    testWidgets('shows Open-Meteo CC BY 4.0 attribution and Fresh chip', (
      tester,
    ) async {
      final weather = OpenMeteoWeatherService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode(<String, dynamic>{
              'current': <String, dynamic>{
                'time': '2026-12-19T12:00',
                'temperature_2m': 28.0,
                'relative_humidity_2m': 55,
                'weather_code': 0,
                'wind_speed_10m': 12.0,
              },
            }),
            200,
          ),
        ),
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

      expect(find.text('Fresh'), findsOneWidget);
      expect(find.text('28.0 °C'), findsOneWidget);
      expect(
        find.text(OpenMeteoWeatherService.attributionText),
        findsOneWidget,
      );
    });

    testWidgets(
      'shows OS settings actions for GPS disabled and deniedForever',
      (
        tester,
      ) async {
        final location = _SettingsMockLocationService(
          permissionState: LocationPermissionState.serviceDisabled,
        );
        final controller = EnvironmentalController(
          locationService: location,
          weatherService: MockWeatherService(),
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

        final locButton = find.byKey(
          const Key('open_location_settings_button'),
        );
        await tester.ensureVisible(locButton);
        await tester.tap(locButton);
        await tester.pump();
        expect(location.locationSettingsCalls, 1);

        location.permissionState = LocationPermissionState.deniedForever;
        await controller.refresh();
        await tester.pumpAndSettle();

        final appButton = find.byKey(const Key('open_app_settings_button'));
        await tester.ensureVisible(appButton);
        await tester.tap(appButton);
        await tester.pump();
        expect(location.appSettingsCalls, 1);
      },
    );

    testWidgets(
      'speaks explicit GPS/weather status via shared SpeechCoordinator and stops cleanly',
      (tester) async {
        final coordinator = _FakeSpeechCoordinator()
          ..pendingOutcome = Completer<SpeechOutcome>();
        addTearDown(coordinator.dispose);

        await tester.pumpWidget(
          wrap(
            EnvironmentalScreen(
              speechCoordinator: coordinator,
              showMockControls: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('LATITUDE'), findsOneWidget);
        expect(find.text('LONGITUDE'), findsOneWidget);
        expect(
          find.byKey(const Key('interactive_gps_flutter_map')),
          findsOneWidget,
        );
        expect(
          find.text('© OpenStreetMap contributors'),
          findsOneWidget,
        );

        final readButton = find.byKey(const Key('gps_read_status_button'));
        await tester.ensureVisible(readButton);
        await tester.tap(readButton);
        await tester.pump();

        expect(coordinator.spoken.length, 1);
        final req = coordinator.spoken.single;
        expect(req.owner, SpeechOwner.environmental);
        expect(req.priority, SpeechPriority.explicit);
        expect(req.interrupt, isTrue);
        expect(req.text, contains('GPS ready at latitude'));
        expect(req.text, contains('25.0 degrees Celsius'));

        final stopButton = find.byKey(const Key('gps_stop_speech_button'));
        expect(stopButton, findsOneWidget);
        await tester.ensureVisible(stopButton);
        await tester.tap(stopButton);
        await tester.pumpAndSettle();

        expect(coordinator.stoppedOwners, contains(SpeechOwner.environmental));
        expect(find.byKey(const Key('gps_read_status_button')), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly at phone and desktop widths with textScale 2.0',
      (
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

        tester.view.physicalSize = const Size(1024, 800);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });
}
