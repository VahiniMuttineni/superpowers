// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../core/services/routing_service.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/environmental_state.dart';
import '../models/location_models.dart';
import '../models/navigation_models.dart';

/// Interactive OpenStreetMap foreground-GPS map widget (Phase B1).
///
/// Compliance & privacy invariants:
/// - Displays live foreground [LocationSnapshot] coordinates only; never
///   persists location history or centers on fabricated fallback coordinates.
/// - Displays visible `© OpenStreetMap contributors` attribution.
/// - Uses a descriptive `userAgentPackageName` on native platforms (note:
///   browsers forbid custom `User-Agent` headers on Flutter Web).
/// - Uses no bulk tile prefetching or destination autocomplete.
/// - Respects high contrast, text scaling, `reduceMotion`, and large touch
///   targets.
class InteractiveLocationMap extends StatefulWidget {
  const InteractiveLocationMap({
    super.key,
    required this.state,
    this.onRefresh,
    this.tileProvider,
    this.route,
    this.source,
    this.destination,
  });

  final EnvironmentalState state;
  final VoidCallback? onRefresh;

  /// Optional tile provider override (used for offline widget tests).
  final TileProvider? tileProvider;

  /// Optional calculated route rendered as a polyline (never fabricated).
  final ComputedRoute? route;

  /// Optional selected origin marker.
  final SelectedPlace? source;

  /// Optional selected destination marker.
  final SelectedPlace? destination;

  static const String osmTileUrlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String osmUserAgentPackageName = 'org.samanvaya.accessibility';
  static const String osmAttributionText = '© OpenStreetMap contributors';
  static const double defaultZoom = 16.0;
  static const double minZoom = 3.0;
  static const double maxZoom = 19.0;

  @override
  State<InteractiveLocationMap> createState() => _InteractiveLocationMapState();
}

class _InteractiveLocationMapState extends State<InteractiveLocationMap> {
  final MapController _mapController = MapController();

  bool _mapReady = false;
  bool _followGps = true;
  bool _hasTileError = false;
  bool _tileErrorScheduled = false;
  int _tileRevision = 0;
  double _currentZoom = InteractiveLocationMap.defaultZoom;

  LocationSnapshot? get _validLocation {
    final loc = widget.state.location;
    return (loc != null && loc.hasValidCoordinates) ? loc : null;
  }

  @override
  void didUpdateWidget(covariant InteractiveLocationMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextRoute = widget.route;
    if (nextRoute != null &&
        nextRoute != oldWidget.route &&
        nextRoute.geometry.length >= 2 &&
        _mapReady) {
      final points = nextRoute.geometry
          .map((pt) => LatLng(pt.latitude, pt.longitude))
          .toList(growable: false);
      final bounds = LatLngBounds.fromPoints(points);
      _followGps = false;
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(40),
          maxZoom: InteractiveLocationMap.maxZoom,
        ),
      );
      return;
    }

    final oldLoc = oldWidget.state.location;
    final nextLoc = _validLocation;
    if (nextLoc == null) {
      return;
    }
    final changed =
        oldLoc == null ||
        oldLoc.latitude != nextLoc.latitude ||
        oldLoc.longitude != nextLoc.longitude;
    if (changed && _mapReady && _followGps) {
      _mapController.move(
        LatLng(nextLoc.latitude, nextLoc.longitude),
        _currentZoom,
      );
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _handleTileError(TileImage tile, Object error, StackTrace? stackTrace) {
    if (!mounted || _hasTileError || _tileErrorScheduled) {
      return;
    }
    _tileErrorScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tileErrorScheduled = false;
      if (!mounted || _hasTileError) {
        return;
      }
      setState(() => _hasTileError = true);
    });
  }

  void _retryTiles() {
    setState(() {
      _hasTileError = false;
      _tileRevision++;
    });
  }

  void _zoomBy(double delta) {
    if (!_mapReady) {
      return;
    }
    final nextZoom = (_mapController.camera.zoom + delta).clamp(
      InteractiveLocationMap.minZoom,
      InteractiveLocationMap.maxZoom,
    );
    _mapController.move(_mapController.camera.center, nextZoom);
    setState(() => _currentZoom = nextZoom);
  }

  void _recenter() {
    final loc = _validLocation;
    if (!_mapReady || loc == null) {
      return;
    }
    setState(() {
      _followGps = true;
      _currentZoom = InteractiveLocationMap.defaultZoom;
    });
    _mapController.move(
      LatLng(loc.latitude, loc.longitude),
      InteractiveLocationMap.defaultZoom,
    );
  }

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final reduceMotion =
        a11y.reduceMotion || MediaQuery.disableAnimationsOf(context);
    final loc = _validLocation;
    final route = widget.route;
    final source = widget.source;
    final destination = widget.destination;
    final hasAnyAnchor =
        loc != null ||
        (route != null && route.geometry.isNotEmpty) ||
        source != null ||
        destination != null;

    if (widget.state.permissionState != LocationPermissionState.granted &&
        !hasAnyAnchor) {
      return _buildPermissionFallbackCard(a11y, colors, textTheme);
    }

    if (!hasAnyAnchor) {
      return _buildAwaitingFixCard(a11y, colors, textTheme, reduceMotion);
    }

    final anchorCoord = loc != null
        ? LatLng(loc.latitude, loc.longitude)
        : (route != null && route.geometry.isNotEmpty)
        ? LatLng(route.geometry.first.latitude, route.geometry.first.longitude)
        : source != null
        ? LatLng(source.coordinate.latitude, source.coordinate.longitude)
        : LatLng(
            destination!.coordinate.latitude,
            destination.coordinate.longitude,
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final mapHeight = constraints.maxWidth >= 600 ? 380.0 : 300.0;
        final center = anchorCoord;
        final rawAccuracy = loc?.accuracyMeters;
        final accuracyMeters =
            (rawAccuracy != null && rawAccuracy.isFinite && rawAccuracy > 0)
            ? rawAccuracy.clamp(1.0, 5000.0)
            : null;
        final borderColor = a11y.highContrast
            ? colors.onSurface
            : a11y.subtleBorder;
        final routePoints = route != null && route.geometry.length >= 2
            ? route.geometry
                  .map((pt) => LatLng(pt.latitude, pt.longitude))
                  .toList(growable: false)
            : const <LatLng>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SamanvayaEyebrow('INTERACTIVE GPS MAP'),
                      const SizedBox(height: 2),
                      Text(
                        'Live foreground location',
                        style: textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
                SamanvayaStatusPill(
                  label: accuracyMeters != null
                      ? '±${accuracyMeters.toStringAsFixed(0)} m'
                      : 'GPS active',
                  icon: Icons.my_location_outlined,
                  backgroundColor: a11y.highContrast
                      ? colors.primaryContainer
                      : a11y.successSoft,
                  foregroundColor: a11y.highContrast
                      ? colors.onPrimaryContainer
                      : a11y.success,
                  borderColor: a11y.highContrast
                      ? colors.onSurface
                      : a11y.success.withValues(alpha: 0.35),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Semantics(
              key: const Key('interactive_gps_map_semantics'),
              container: true,
              label:
                  'Interactive OpenStreetMap centered on latitude '
                  '${center.latitude.toStringAsFixed(4)}, longitude '
                  '${center.longitude.toStringAsFixed(4)}'
                  '${accuracyMeters != null ? ', accuracy within ${accuracyMeters.toStringAsFixed(0)} meters' : ''}. '
                  '${routePoints.isNotEmpty ? 'Route polyline displayed. ' : ''}'
                  'Zoom level ${_currentZoom.toStringAsFixed(0)}. '
                  '${_hasTileError ? 'Map tiles failed to load; GPS coordinates remain active.' : 'Use zoom and recenter buttons to adjust the map.'}',
              child: Container(
                height: mapHeight,
                decoration: BoxDecoration(
                  color: a11y.secondarySurface,
                  borderRadius: BorderRadius.circular(a11y.cardRadius - 2),
                  border: Border.all(
                    color: borderColor,
                    width: a11y.borderWidth,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    (a11y.cardRadius - 3).clamp(0.0, 24.0),
                  ),
                  child: Stack(
                    children: <Widget>[
                      FlutterMap(
                        key: const Key('interactive_gps_flutter_map'),
                        mapController: _mapController,
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: _currentZoom,
                          minZoom: InteractiveLocationMap.minZoom,
                          maxZoom: InteractiveLocationMap.maxZoom,
                          onMapReady: () {
                            if (mounted) {
                              setState(() => _mapReady = true);
                            }
                          },
                          onPositionChanged: (camera, hasGesture) {
                            _currentZoom = camera.zoom;
                            if (hasGesture && _followGps && mounted) {
                              setState(() => _followGps = false);
                            }
                          },
                        ),
                        children: <Widget>[
                          TileLayer(
                            key: ValueKey<int>(_tileRevision),
                            urlTemplate:
                                InteractiveLocationMap.osmTileUrlTemplate,
                            subdomains: const <String>[],
                            userAgentPackageName:
                                InteractiveLocationMap.osmUserAgentPackageName,
                            tileProvider: widget.tileProvider,
                            tileDisplay: reduceMotion
                                ? const TileDisplay.instantaneous()
                                : const TileDisplay.fadeIn(),
                            evictErrorTileStrategy:
                                EvictErrorTileStrategy.notVisibleRespectMargin,
                            errorTileCallback: _handleTileError,
                          ),
                          if (routePoints.isNotEmpty)
                            PolylineLayer(
                              key: const Key('gps_map_route_polyline_layer'),
                              polylines: <Polyline>[
                                Polyline(
                                  points: routePoints,
                                  strokeWidth: a11y.highContrast ? 6.0 : 5.0,
                                  color: a11y.highContrast
                                      ? colors.primary
                                      : colors.primary.withValues(alpha: 0.9),
                                ),
                              ],
                            ),
                          if (accuracyMeters != null && loc != null)
                            CircleLayer(
                              circles: <CircleMarker>[
                                CircleMarker(
                                  point: LatLng(loc.latitude, loc.longitude),
                                  radius: accuracyMeters,
                                  useRadiusInMeter: true,
                                  color:
                                      (a11y.highContrast
                                              ? colors.primary
                                              : a11y.accent)
                                          .withValues(alpha: 0.18),
                                  borderColor: a11y.highContrast
                                      ? colors.onSurface
                                      : a11y.accent,
                                  borderStrokeWidth: a11y.highContrast
                                      ? 2.5
                                      : 1.5,
                                ),
                              ],
                            ),
                          MarkerLayer(
                            markers: <Marker>[
                              if (source != null)
                                Marker(
                                  point: LatLng(
                                    source.coordinate.latitude,
                                    source.coordinate.longitude,
                                  ),
                                  width: 40,
                                  height: 40,
                                  child: Semantics(
                                    key: const Key('gps_map_source_marker'),
                                    label: 'Starting point: ${source.label}',
                                    child: Icon(
                                      Icons.trip_origin,
                                      size: 28,
                                      color: a11y.highContrast
                                          ? colors.onSurface
                                          : a11y.success,
                                    ),
                                  ),
                                ),
                              if (destination != null)
                                Marker(
                                  point: LatLng(
                                    destination.coordinate.latitude,
                                    destination.coordinate.longitude,
                                  ),
                                  width: 40,
                                  height: 40,
                                  child: Semantics(
                                    key: const Key(
                                      'gps_map_destination_marker',
                                    ),
                                    label: 'Destination: ${destination.label}',
                                    child: Icon(
                                      Icons.location_on,
                                      size: 32,
                                      color: a11y.highContrast
                                          ? colors.onSurface
                                          : colors.error,
                                    ),
                                  ),
                                ),
                              if (loc != null)
                                Marker(
                                  point: LatLng(loc.latitude, loc.longitude),
                                  width: 44,
                                  height: 44,
                                  child: Semantics(
                                    label:
                                        'Current location marker at '
                                        '${loc.latitude.toStringAsFixed(4)}, '
                                        '${loc.longitude.toStringAsFixed(4)}',
                                    child: _CurrentLocationPin(a11y: a11y),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      // Accessible zoom & recenter controls.
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _MapControlButton(
                              key: const Key('gps_map_zoom_in_button'),
                              icon: Icons.add,
                              tooltip: 'Zoom in',
                              onPressed: () => _zoomBy(1),
                              a11y: a11y,
                              colors: colors,
                            ),
                            const SizedBox(height: 6),
                            _MapControlButton(
                              key: const Key('gps_map_zoom_out_button'),
                              icon: Icons.remove,
                              tooltip: 'Zoom out',
                              onPressed: () => _zoomBy(-1),
                              a11y: a11y,
                              colors: colors,
                            ),
                            const SizedBox(height: 6),
                            _MapControlButton(
                              key: const Key('gps_map_recenter_button'),
                              icon: _followGps
                                  ? Icons.my_location
                                  : Icons.location_searching,
                              tooltip: 'Recenter on current location',
                              onPressed: _recenter,
                              isActive: _followGps,
                              a11y: a11y,
                              colors: colors,
                            ),
                          ],
                        ),
                      ),
                      // Coordinate anchor pill (top-left).
                      Positioned(
                        top: 10,
                        left: 10,
                        child: ExcludeSemantics(
                          child: SamanvayaStatusPill(
                            label:
                                '${center.latitude.toStringAsFixed(4)}, '
                                '${center.longitude.toStringAsFixed(4)}',
                            icon: Icons.pin_drop_outlined,
                            backgroundColor: colors.surface.withValues(
                              alpha: a11y.highContrast ? 1.0 : 0.94,
                            ),
                            foregroundColor: colors.onSurface,
                            borderColor: borderColor,
                          ),
                        ),
                      ),
                      // Tile failure recovery banner (does not hide GPS marker).
                      if (_hasTileError)
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 42,
                          child: Container(
                            key: const Key('gps_map_tile_error_banner'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: colors.errorContainer,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: a11y.highContrast
                                    ? colors.onSurface
                                    : colors.error,
                                width: a11y.borderWidth,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                Icon(
                                  Icons.wifi_off_outlined,
                                  size: 16,
                                  color: colors.onErrorContainer,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Map tiles could not load. GPS coordinates remain active.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: colors.onErrorContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  key: const Key('gps_map_retry_tiles_button'),
                                  onPressed: _retryTiles,
                                  child: Text(
                                    'Retry',
                                    style: TextStyle(
                                      color: colors.onErrorContainer,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      // Mandatory visible OpenStreetMap attribution.
                      Positioned(
                        left: 10,
                        bottom: 10,
                        child: Semantics(
                          label:
                              'Map data attribution: OpenStreetMap contributors',
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surface.withValues(
                                alpha: a11y.highContrast ? 1.0 : 0.92,
                              ),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: borderColor,
                                width: a11y.borderWidth,
                              ),
                            ),
                            child: Text(
                              InteractiveLocationMap.osmAttributionText,
                              key: const Key('gps_map_osm_attribution'),
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Map tiles are fetched on demand from OpenStreetMap (no bulk offline caching). '
              'Destination search and walking/wheelchair routing will be added in Phase B2.',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPermissionFallbackCard(
    AccessibilityThemeExtension a11y,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    final (
      String title,
      String detail,
    ) = switch (widget.state.permissionState) {
      LocationPermissionState.denied => (
        'Location permission required to show the map',
        'Allow foreground location access to center the OpenStreetMap view on your current position.',
      ),
      LocationPermissionState.deniedForever => (
        'Location permission is blocked',
        'Enable location access in your device or browser settings to display the live GPS map.',
      ),
      LocationPermissionState.serviceDisabled => (
        'Location services are turned off',
        'Turn on GPS/location services on your device and refresh to view the interactive map.',
      ),
      LocationPermissionState.unavailable => (
        'Foreground GPS is unavailable',
        'This device or browser does not report foreground location, so no map position is simulated.',
      ),
      LocationPermissionState.granted => (
        'Waiting for GPS fix',
        'Centering the map once a valid foreground location arrives.',
      ),
    };

    return Semantics(
      key: const Key('gps_map_permission_fallback'),
      container: true,
      liveRegion: true,
      label: '$title. $detail',
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(a11y.cardPadding),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(a11y.cardRadius - 2),
          border: Border.all(
            color: a11y.highContrast ? colors.onSurface : a11y.subtleBorder,
            width: a11y.borderWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SamanvayaEyebrow('INTERACTIVE GPS MAP'),
            const SizedBox(height: 6),
            Text(title, style: textTheme.titleSmall),
            const SizedBox(height: 6),
            Text(
              detail,
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (widget.onRefresh != null) ...<Widget>[
              SizedBox(height: a11y.itemSpacing),
              OutlinedButton.icon(
                key: const Key('gps_map_retry_permission_button'),
                style: OutlinedButton.styleFrom(
                  minimumSize: Size(140, a11y.minTouchTarget),
                ),
                onPressed: widget.onRefresh,
                icon: const Icon(Icons.my_location_outlined),
                label: const Text('Retry location'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAwaitingFixCard(
    AccessibilityThemeExtension a11y,
    ColorScheme colors,
    TextTheme textTheme,
    bool reduceMotion,
  ) {
    return Semantics(
      key: const Key('gps_map_loading_state'),
      container: true,
      liveRegion: true,
      label: 'Waiting for a foreground GPS fix to display the interactive map.',
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(a11y.cardPadding),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(a11y.cardRadius - 2),
          border: Border.all(
            color: a11y.highContrast ? colors.onSurface : a11y.subtleBorder,
            width: a11y.borderWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SamanvayaEyebrow('INTERACTIVE GPS MAP'),
            const SizedBox(height: 6),
            Text(
              'Waiting for a foreground GPS fix…',
              style: textTheme.titleSmall,
            ),
            if (!reduceMotion) ...<Widget>[
              const SizedBox(height: 10),
              const LinearProgressIndicator(),
            ],
            const SizedBox(height: 8),
            Text(
              'The map will center automatically once your device shares a valid coordinate.',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrentLocationPin extends StatelessWidget {
  const _CurrentLocationPin({required this.a11y});

  final AccessibilityThemeExtension a11y;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final fill = a11y.highContrast ? colors.primary : a11y.accent;
    final ring = a11y.highContrast ? colors.onPrimary : colors.surface;
    return Center(
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill,
          border: Border.all(color: ring, width: 3),
          boxShadow: a11y.highContrast
              ? null
              : const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x4029221D),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
      ),
    );
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    required this.a11y,
    required this.colors,
    this.isActive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final AccessibilityThemeExtension a11y;
  final ColorScheme colors;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final size = a11y.minTouchTarget.clamp(44.0, 56.0);
    final bg = isActive ? colors.primary : colors.surface;
    final fg = isActive ? colors.onPrimary : colors.onSurface;
    final border = a11y.highContrast ? colors.onSurface : a11y.subtleBorder;

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: bg,
          elevation: a11y.highContrast ? 0 : 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: border, width: a11y.borderWidth),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onPressed,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, color: fg, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}
