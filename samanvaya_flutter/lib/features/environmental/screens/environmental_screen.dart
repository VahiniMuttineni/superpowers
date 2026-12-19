// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../models/environmental_state.dart';
import '../models/location_models.dart';
import '../providers/environmental_controller.dart';
import '../services/geolocator_location_service.dart';
import '../services/location_service.dart';
import '../services/motion_sensor_service.dart';
import '../services/open_meteo_weather_service.dart';
import '../services/sensors_plus_motion_service.dart';
import '../services/weather_service.dart';
import '../widgets/environmental_alert_banner.dart';
import '../widgets/location_status_card.dart';
import '../widgets/motion_status_tile.dart';
import '../widgets/weather_summary_card.dart';

/// Entry screen for Member 4's Environmental module (`/environmental`).
///
/// Supports both mock demo mode (default for offline previews and tests) and
/// live foreground GPS + Open-Meteo HTTPS weather ([useLiveServices]).
class EnvironmentalScreen extends StatefulWidget {
  const EnvironmentalScreen({
    super.key,
    this.controller,
    this.showMockControls = true,
    this.useLiveServices = false,
  });

  /// Optional external controller (primarily for tests or parent wiring).
  final EnvironmentalController? controller;

  /// Shows interactive mock scenario chips for demoing alerts and edge states.
  final bool showMockControls;

  /// When `true` and [controller] is omitted, wires `GeolocatorLocationService`,
  /// `OpenMeteoWeatherService`, and optional `SensorsPlusMotionService`.
  final bool useLiveServices;

  @override
  State<EnvironmentalScreen> createState() => _EnvironmentalScreenState();
}

class _EnvironmentalScreenState extends State<EnvironmentalScreen> {
  EnvironmentalController? _ownedController;
  OpenMeteoWeatherService? _ownedOpenMeteo;
  MockWeatherScenario _selectedScenario = MockWeatherScenario.pleasant;
  LocationPermissionState _selectedPermission = LocationPermissionState.granted;

  EnvironmentalController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      if (widget.useLiveServices) {
        _ownedOpenMeteo = OpenMeteoWeatherService();
        _ownedController = EnvironmentalController(
          locationService: GeolocatorLocationService(),
          weatherService: _ownedOpenMeteo!,
          motionSensorService: SensorsPlusMotionService(),
        );
      } else {
        _ownedController = EnvironmentalController(
          locationService: MockLocationService(),
          weatherService: MockWeatherService(),
          motionSensorService: MockMotionSensorService(),
        );
      }
    }
    _controller.refresh();
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    _ownedOpenMeteo?.dispose();
    super.dispose();
  }

  Future<void> _openLocationSettings() async {
    final opened = await _controller.openLocationSettings();
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Open your device or browser settings to enable location services.',
            ),
          ),
        );
    }
  }

  Future<void> _openAppSettings() async {
    final opened = await _controller.openAppSettings();
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Open your device or browser app permissions to allow location access.',
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Environmental'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh environmental data',
            onPressed: _controller.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final state = _controller.state;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 760;
                final maxWidth = isWide ? 960.0 : 560.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(a11y.pagePadding),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildMainContent(
                            state: state,
                            isWide: isWide,
                            a11y: a11y,
                            textTheme: textTheme,
                            colors: colors,
                          ),
                          if (widget.showMockControls) ...<Widget>[
                            SizedBox(height: a11y.sectionSpacing),
                            _buildMockScenarioPanel(
                              a11y: a11y,
                              textTheme: textTheme,
                            ),
                          ],
                          SizedBox(height: a11y.sectionSpacing),
                          Text(
                            'Informational advisories only · not a safety-critical navigation system.',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Live weather integration powered by ${OpenMeteoWeatherService.attributionText}.',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildMainContent({
    required EnvironmentalState state,
    required bool isWide,
    required AccessibilityThemeExtension a11y,
    required TextTheme textTheme,
    required ColorScheme colors,
  }) {
    switch (state.status) {
      case EnvironmentalStatus.loading:
        return Card(
          child: Padding(
            padding: EdgeInsets.all(a11y.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Loading environment…', style: textTheme.titleMedium),
                SizedBox(height: a11y.itemSpacing),
                if (!a11y.reduceMotion) ...<Widget>[
                  const LinearProgressIndicator(),
                  SizedBox(height: a11y.itemSpacing),
                ],
                Text(
                  'Checking foreground location, weather, and optional motion sensor.',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        );

      case EnvironmentalStatus.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _StatusMessageCard(
              icon: Icons.error_outline,
              title: 'Unable to load environmental info',
              message:
                  state.errorMessage ??
                  'An unexpected error occurred while reading environmental data.',
              accentColor: colors.error,
              onRetry: _controller.refresh,
            ),
            SizedBox(height: a11y.itemSpacing),
            LocationStatusCard(
              permissionState: state.permissionState,
              location: state.location,
              onOpenLocationSettings: _openLocationSettings,
              onOpenAppSettings: _openAppSettings,
            ),
            SizedBox(height: a11y.itemSpacing),
            MotionStatusTile(
              status: state.motionStatus,
              snapshot: state.motion,
            ),
          ],
        );

      case EnvironmentalStatus.unavailable:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _StatusMessageCard(
              icon: Icons.info_outline,
              title: 'Environmental data unavailable',
              message:
                  state.unavailableMessage ??
                  'Location or environmental data is not available on this device.',
              accentColor: colors.onSurfaceVariant,
              onRetry: _controller.refresh,
            ),
            SizedBox(height: a11y.itemSpacing),
            LocationStatusCard(
              permissionState: state.permissionState,
              location: state.location,
              onOpenLocationSettings: _openLocationSettings,
              onOpenAppSettings: _openAppSettings,
            ),
            SizedBox(height: a11y.itemSpacing),
            MotionStatusTile(
              status: state.motionStatus,
              snapshot: state.motion,
            ),
          ],
        );

      case EnvironmentalStatus.success:
        final report = state.weather;
        final alerts = state.visibleAlerts;

        final primaryCards = <Widget>[
          if (report != null)
            WeatherSummaryCard(
              report: report,
              providerLabel: _controller.weatherProviderLabel,
              attributionText: _controller.weatherAttributionText,
              staleNotice: state.errorMessage,
            ),
          LocationStatusCard(
            permissionState: state.permissionState,
            location: state.location,
            onOpenLocationSettings: _openLocationSettings,
            onOpenAppSettings: _openAppSettings,
          ),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (isWide && primaryCards.length == 2)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: primaryCards[0]),
                  SizedBox(width: a11y.itemSpacing),
                  Expanded(child: primaryCards[1]),
                ],
              )
            else ...<Widget>[
              for (var i = 0; i < primaryCards.length; i++) ...<Widget>[
                primaryCards[i],
                if (i < primaryCards.length - 1)
                  SizedBox(height: a11y.itemSpacing),
              ],
            ],
            SizedBox(height: a11y.sectionSpacing),
            Text('Advisories', style: textTheme.titleMedium),
            SizedBox(height: a11y.itemSpacing),
            if (!state.visualAlertsEnabled)
              Card(
                child: Padding(
                  padding: EdgeInsets.all(a11y.cardPadding),
                  child: Text(
                    'Visual alerts are currently turned off in your alert settings.',
                    style: textTheme.bodyMedium,
                  ),
                ),
              )
            else if (alerts.isEmpty)
              Card(
                child: Padding(
                  padding: EdgeInsets.all(a11y.cardPadding),
                  child: Row(
                    children: <Widget>[
                      ExcludeSemantics(
                        child: Icon(
                          Icons.check_circle_outline,
                          color: colors.primary,
                        ),
                      ),
                      SizedBox(width: a11y.itemSpacing),
                      Expanded(
                        child: Text(
                          'No active environmental advisories right now.',
                          style: textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (var i = 0; i < alerts.length; i++) ...<Widget>[
                EnvironmentalAlertBanner(
                  alert: alerts[i],
                  sensoryFriendlyMode: state.sensoryFriendlyMode,
                ),
                if (i < alerts.length - 1) SizedBox(height: a11y.itemSpacing),
              ],
            SizedBox(height: a11y.sectionSpacing),
            MotionStatusTile(
              status: state.motionStatus,
              snapshot: state.motion,
            ),
          ],
        );
    }
  }

  Widget _buildMockScenarioPanel({
    required AccessibilityThemeExtension a11y,
    required TextTheme textTheme,
  }) {
    return Card(
      child: ExpansionTile(
        title: const Text('Mock demo scenarios'),
        subtitle: const Text('Preview weather alerts and permission states'),
        childrenPadding: EdgeInsets.fromLTRB(
          a11y.cardPadding,
          0,
          a11y.cardPadding,
          a11y.cardPadding,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Weather scenario', style: textTheme.titleSmall),
          SizedBox(height: a11y.itemSpacing / 2),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: MockWeatherScenario.values
                .map(
                  (scenario) => ChoiceChip(
                    label: Text(_weatherLabel(scenario)),
                    selected: _selectedScenario == scenario,
                    onSelected: (_) {
                      setState(() {
                        _selectedScenario = scenario;
                      });
                      _controller.selectMockWeatherScenario(scenario);
                    },
                  ),
                )
                .toList(growable: false),
          ),
          SizedBox(height: a11y.itemSpacing),
          Text('Location state', style: textTheme.titleSmall),
          SizedBox(height: a11y.itemSpacing / 2),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: LocationPermissionState.values
                .map(
                  (permission) => ChoiceChip(
                    label: Text(_permissionLabel(permission)),
                    selected: _selectedPermission == permission,
                    onSelected: (_) {
                      setState(() {
                        _selectedPermission = permission;
                      });
                      _controller.selectMockLocationPermission(permission);
                    },
                  ),
                )
                .toList(growable: false),
          ),
        ],
      ),
    );
  }

  static String _weatherLabel(MockWeatherScenario scenario) {
    return switch (scenario) {
      MockWeatherScenario.pleasant => 'Mild',
      MockWeatherScenario.extremeHeat => 'Extreme heat',
      MockWeatherScenario.heavyRain => 'Heavy rain',
      MockWeatherScenario.thunderstorm => 'Thunderstorm',
      MockWeatherScenario.coldSnap => 'Cold snap',
      MockWeatherScenario.staleCache => 'Stale cache',
      MockWeatherScenario.networkError => 'Network error',
    };
  }

  static String _permissionLabel(LocationPermissionState state) {
    return switch (state) {
      LocationPermissionState.granted => 'Granted',
      LocationPermissionState.denied => 'Denied',
      LocationPermissionState.deniedForever => 'Denied forever',
      LocationPermissionState.serviceDisabled => 'GPS off',
      LocationPermissionState.unavailable => 'Unavailable',
    };
  }
}

class _StatusMessageCard extends StatelessWidget {
  const _StatusMessageCard({
    required this.icon,
    required this.title,
    required this.message,
    required this.accentColor,
    required this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color accentColor;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(a11y.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: Icon(icon, size: 28, color: accentColor),
                ),
                SizedBox(width: a11y.itemSpacing),
                Expanded(child: Text(title, style: textTheme.titleMedium)),
              ],
            ),
            SizedBox(height: a11y.itemSpacing),
            Text(message, style: textTheme.bodyMedium),
            SizedBox(height: a11y.sectionSpacing),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
