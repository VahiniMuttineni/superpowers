// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/core/services/destination_search_service.dart';
import 'package:samanvaya/core/services/routing_service.dart';
import 'package:samanvaya/features/environmental/models/environmental_state.dart';
import 'package:samanvaya/features/environmental/models/location_models.dart';
import 'package:samanvaya/features/environmental/models/navigation_models.dart';
import 'package:samanvaya/features/environmental/providers/navigation_controller.dart';
import 'package:samanvaya/features/environmental/services/location_service.dart';
import 'package:samanvaya/features/environmental/widgets/interactive_location_map.dart';
import 'package:samanvaya/features/environmental/widgets/navigation_search_panel.dart';
import 'package:samanvaya/features/environmental/widgets/route_navigation_panel.dart';

final Uint8List _transparentPng = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

class _MemoryTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(_transparentPng);
}

void main() {
  final sampleLoc = LocationSnapshot(
    latitude: 17.3850,
    longitude: 78.4867,
    accuracyMeters: 15,
    capturedAt: DateTime.utc(2026, 12, 19, 12, 0),
  );

  Widget wrap(
    Widget child, {
    bool highContrast = false,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: AppTheme.build(highContrast: highContrast, textScale: textScale),
      home: Builder(
        builder: (context) => AppTheme.applyAccessibilityMediaQuery(
          context: context,
          textScale: textScale,
          reduceMotion: true,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'search, select wheelchair mode, calculate route, render polyline, and expand instructions',
    (tester) async {
      final controller = NavigationController(
        locationService: MockLocationService(sampleLocation: sampleLoc),
        destinationSearchService: MockDestinationSearchService(),
        routingService: MockRoutingService(),
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        wrap(
          Column(
            children: <Widget>[
              NavigationSearchPanel(controller: controller),
              const SizedBox(height: 12),
              ListenableBuilder(
                listenable: controller,
                builder: (_, _) => InteractiveLocationMap(
                  state: EnvironmentalState(
                    status: EnvironmentalStatus.success,
                    location: sampleLoc,
                  ),
                  tileProvider: _MemoryTileProvider(),
                  route: controller.state.route,
                  source: controller.state.source,
                  destination: controller.state.destination,
                ),
              ),
              const SizedBox(height: 12),
              RouteNavigationPanel(controller: controller),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Use current location as source.
      await tester.tap(
        find.byKey(const Key('nav_use_current_location_button')),
      );
      await tester.pumpAndSettle();

      // Enter destination and explicitly press Search.
      await tester.enterText(
        find.byKey(const Key('nav_destination_input')),
        'Transit Stop',
      );
      await tester.tap(find.byKey(const Key('nav_destination_search_button')));
      await tester.pumpAndSettle();

      expect(find.text('Mock Central Transit Stop'), findsOneWidget);
      await tester.tap(find.byKey(const Key('nav_search_result_0')));
      await tester.pumpAndSettle();

      // Switch to wheelchair-oriented mode and calculate route.
      await tester.tap(find.byKey(const Key('nav_mode_wheelchair_chip')));
      await tester.pumpAndSettle();

      final getDirections = find.byKey(const Key('nav_get_directions_button'));
      await tester.ensureVisible(getDirections);
      await tester.tap(getDirections);
      await tester.pumpAndSettle();

      expect(find.byType(PolylineLayer), findsOneWidget);
      expect(
        find.byKey(const Key('nav_wheelchair_disclaimer')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('nav_maneuver_card')), findsOneWidget);
      expect(find.byKey(const Key('nav_start_button')), findsOneWidget);
      expect(find.byKey(const Key('nav_instructions_tile')), findsOneWidget);
      expect(find.text('450 m'), findsOneWidget);
      expect(find.text('7 min'), findsOneWidget);

      // Expand ordered route instructions list.
      await tester.ensureVisible(
        find.byKey(const Key('nav_instructions_tile')),
      );
      await tester.tap(find.byKey(const Key('nav_instructions_tile')));
      await tester.pumpAndSettle();
      expect(
        find.text('Mock step 2: Arrive at destination on the right.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'renders cleanly at 360px and 1024px with highContrast and textScale 2.0',
    (
      tester,
    ) async {
      final controller = NavigationController(
        locationService: MockLocationService(sampleLocation: sampleLoc),
        destinationSearchService: MockDestinationSearchService(),
        routingService: MockRoutingService(),
      );
      addTearDown(controller.dispose);
      await controller.useCurrentLocationAsSource();
      controller.selectSearchResult(
        NavigationSearchTarget.destination,
        const DestinationResult(
          displayName: 'Transit Stop',
          coordinate: GeoCoordinate(latitude: 17.3900, longitude: 78.4900),
          provider: 'mock',
          attribution: 'Mock fixture',
          isMockData: true,
        ),
      );
      await controller.calculateRoute();

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        wrap(
          Column(
            children: <Widget>[
              NavigationSearchPanel(controller: controller),
              const SizedBox(height: 12),
              RouteNavigationPanel(controller: controller),
            ],
          ),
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
}
