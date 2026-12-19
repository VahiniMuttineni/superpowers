// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/app/theme/app_theme.dart';
import 'package:samanvaya/features/environmental/models/environmental_state.dart';
import 'package:samanvaya/features/environmental/models/location_models.dart';
import 'package:samanvaya/features/environmental/widgets/interactive_location_map.dart';

/// 1x1 transparent PNG so widget tests never hit network tile servers.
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

class _FakeTileProvider extends TileProvider {
  _FakeTileProvider({this.shouldFail = false});

  bool shouldFail;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    if (shouldFail) {
      return _FailingImageProvider();
    }
    return MemoryImage(_transparentPng);
  }
}

class _FailingImageProvider extends ImageProvider<_FailingImageProvider> {
  @override
  Future<_FailingImageProvider> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<_FailingImageProvider>(this);

  @override
  ImageStreamCompleter loadImage(
    _FailingImageProvider key,
    ImageDecoderCallback decode,
  ) {
    return OneFrameImageStreamCompleter(
      Future<ImageInfo>.error(StateError('Simulated tile failure')),
    );
  }
}

void main() {
  final sampleLocation = LocationSnapshot(
    latitude: 17.3850,
    longitude: 78.4867,
    accuracyMeters: 24,
    capturedAt: DateTime.utc(2026, 12, 19, 12, 0),
  );

  Widget wrap(
    Widget child, {
    bool highContrast = false,
    bool reduceMotion = false,
    double textScale = 1.0,
  }) {
    return MaterialApp(
      theme: AppTheme.build(
        highContrast: highContrast,
        textScale: textScale,
      ),
      home: Builder(
        builder: (context) => AppTheme.applyAccessibilityMediaQuery(
          context: context,
          textScale: textScale,
          reduceMotion: reduceMotion,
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

  group('InteractiveLocationMap', () {
    testWidgets(
      'renders live map, marker, accuracy circle, attribution, and zoom/recenter controls',
      (tester) async {
        final tileProvider = _FakeTileProvider();
        await tester.pumpWidget(
          wrap(
            InteractiveLocationMap(
              state: EnvironmentalState(
                status: EnvironmentalStatus.success,
                location: sampleLocation,
              ),
              tileProvider: tileProvider,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('interactive_gps_flutter_map')),
          findsOneWidget,
        );
        expect(find.byType(MarkerLayer), findsOneWidget);
        expect(find.byType(CircleLayer), findsOneWidget);
        expect(
          find.byKey(const Key('gps_map_osm_attribution')),
          findsOneWidget,
        );
        expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
        expect(find.text('17.3850, 78.4867'), findsOneWidget);
        expect(find.text('±24 m'), findsOneWidget);

        // Accessible touch target sizes (>= 44dp).
        final zoomIn = find.byKey(const Key('gps_map_zoom_in_button'));
        final zoomOut = find.byKey(const Key('gps_map_zoom_out_button'));
        final recenter = find.byKey(const Key('gps_map_recenter_button'));
        expect(tester.getSize(zoomIn).width, greaterThanOrEqualTo(44));
        expect(tester.getSize(zoomIn).height, greaterThanOrEqualTo(44));

        await tester.tap(zoomIn);
        await tester.pump();
        await tester.tap(zoomOut);
        await tester.pump();
        await tester.tap(recenter);
        await tester.pump();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'shows honest permission fallback with retry without fabricating map',
      (tester) async {
        var retries = 0;
        for (final permission in <LocationPermissionState>[
          LocationPermissionState.denied,
          LocationPermissionState.deniedForever,
          LocationPermissionState.serviceDisabled,
          LocationPermissionState.unavailable,
        ]) {
          await tester.pumpWidget(
            wrap(
              InteractiveLocationMap(
                state: EnvironmentalState(
                  status: EnvironmentalStatus.unavailable,
                  permissionState: permission,
                  unavailableMessage: 'Permission state test',
                ),
                onRefresh: () => retries++,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('interactive_gps_flutter_map')),
            findsNothing,
          );
          expect(
            find.byKey(const Key('gps_map_permission_fallback')),
            findsOneWidget,
          );
        }

        await tester.tap(
          find.byKey(const Key('gps_map_retry_permission_button')),
        );
        expect(retries, 1);
      },
    );

    testWidgets(
      'shows awaiting GPS fix card and honors reduceMotion',
      (tester) async {
        await tester.pumpWidget(
          wrap(
            const InteractiveLocationMap(
              state: EnvironmentalState(status: EnvironmentalStatus.loading),
            ),
            reduceMotion: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('gps_map_loading_state')),
          findsOneWidget,
        );
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(
          find.byKey(const Key('interactive_gps_flutter_map')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'shows tile error banner without hiding GPS marker and retries cleanly',
      (tester) async {
        final tileProvider = _FakeTileProvider(shouldFail: true);
        await tester.pumpWidget(
          wrap(
            InteractiveLocationMap(
              state: EnvironmentalState(
                status: EnvironmentalStatus.success,
                location: sampleLocation,
              ),
              tileProvider: tileProvider,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          find.byKey(const Key('gps_map_tile_error_banner')),
          findsOneWidget,
        );
        expect(find.byType(MarkerLayer), findsOneWidget);
        expect(find.text('17.3850, 78.4867'), findsOneWidget);

        tileProvider.shouldFail = false;
        await tester.tap(find.byKey(const Key('gps_map_retry_tiles_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          find.byKey(const Key('gps_map_tile_error_banner')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'renders cleanly at phone and desktop widths with highContrast and textScale 2.0',
      (tester) async {
        final tileProvider = _FakeTileProvider();
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          wrap(
            InteractiveLocationMap(
              state: EnvironmentalState(
                status: EnvironmentalStatus.success,
                location: sampleLocation,
              ),
              tileProvider: tileProvider,
            ),
            highContrast: true,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byType(FlutterMap)).height, closeTo(300, 5));
        expect(tester.takeException(), isNull);

        tester.view.physicalSize = const Size(1024, 800);
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byType(FlutterMap)).height, closeTo(380, 5));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
