import 'package:flutter/foundation.dart';
// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../client.dart' as app_client;
import '../../../core/services/app_shell_contract.dart';
import '../../../core/services/destination_search_service.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/services/routing_service.dart';
import '../../../core/services/speech_coordinator.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/environmental_state.dart';
import '../models/location_models.dart';
import '../providers/environmental_controller.dart';
import '../providers/navigation_controller.dart';
import '../services/geolocator_location_service.dart';
import '../services/location_service.dart';
import '../services/motion_sensor_service.dart';
import '../services/navigation_position_stream.dart';
import '../services/open_meteo_weather_service.dart';
import '../services/sensors_plus_motion_service.dart';
import '../services/weather_service.dart';
import '../widgets/environmental_alert_banner.dart';
import '../widgets/gps_guidance_panel.dart';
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
    this.speechCoordinator,
    this.mapTileProvider,
    this.navigationController,
    this.routingService,
    this.destinationSearchService,
    this.visualNavigationOnly = false,
  });

  /// Optional external controller (primarily for tests or parent wiring).
  final EnvironmentalController? controller;

  /// Shows interactive mock scenario chips for demoing alerts and edge states.
  final bool showMockControls;

  /// When `true` and [controller] is omitted, wires `GeolocatorLocationService`,
  /// `OpenMeteoWeatherService`, and optional `SensorsPlusMotionService`.
  final bool useLiveServices;

  /// Optional external speech coordinator override (primarily for tests).
  final SpeechCoordinator? speechCoordinator;

  /// Optional tile provider override forwarded to the interactive GPS map.
  final TileProvider? mapTileProvider;

  /// Optional externally owned navigation controller (primarily for tests).
  final NavigationController? navigationController;

  /// Optional routing service override (used when [navigationController] is null).
  final RoutingService? routingService;

  /// Optional destination search service override (used when [navigationController] is null).
  final DestinationSearchService? destinationSearchService;

  /// When `true` (Hearing Assistance), focuses on GPS, interactive map,
  /// walking/wheelchair routes, and visual turn-by-turn directions without
  /// automatically activating spoken navigation guidance.
  final bool visualNavigationOnly;

  @override
  State<EnvironmentalScreen> createState() => _EnvironmentalScreenState();
}

class _EnvironmentalScreenState extends State<EnvironmentalScreen> {
  EnvironmentalController? _ownedController;
  NavigationController? _ownedNavigationController;
  OpenMeteoWeatherService? _ownedOpenMeteo;
  LocationService? _locationServiceForNav;
  MockWeatherScenario _selectedScenario = MockWeatherScenario.pleasant;
  LocationPermissionState _selectedPermission = LocationPermissionState.granted;
  SpeechCoordinator? _speechCoordinator;
  ValueListenable<PreferencesState>? _boundPreferencesState;
  bool _isSpeakingStatus = false;
  String? _speechNotice;
  bool _navInitialized = false;

  EnvironmentalController get _controller =>
      widget.controller ?? _ownedController!;

  NavigationController? get _navigationController =>
      widget.navigationController ?? _ownedNavigationController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final deps = context
        .dependOnInheritedWidgetOfExactType<AppDependenciesScope>()
        ?.dependencies;
    _speechCoordinator = widget.speechCoordinator ?? deps?.speechCoordinator;

    if (!_navInitialized) {
      _navInitialized = true;
      if (widget.navigationController == null) {
        final RoutingService resolvedRouting;
        final DestinationSearchService resolvedSearch;
        final NavigationPositionStream? resolvedStream;
        if (widget.useLiveServices) {
          resolvedRouting =
              widget.routingService ?? _createLiveRoutingService();
          resolvedSearch =
              widget.destinationSearchService ??
              _createLiveDestinationSearchService();
          resolvedStream = const GeolocatorNavigationPositionStream();
        } else {
          resolvedRouting = widget.routingService ?? MockRoutingService();
          resolvedSearch =
              widget.destinationSearchService ?? MockDestinationSearchService();
          resolvedStream = null;
        }
        _ownedNavigationController = NavigationController(
          locationService: _locationServiceForNav ?? MockLocationService(),
          destinationSearchService: resolvedSearch,
          routingService: resolvedRouting,
          positionStream: resolvedStream,
          speechCoordinator: _speechCoordinator,
          audioAlertsEnabled:
              deps?.preferencesService.state.value.current.audioAlertsEnabled ??
              true,
          initialMuted: widget.visualNavigationOnly,
        );
      }
    }

    final nextPrefs = deps?.preferencesService.state;
    if (!identical(_boundPreferencesState, nextPrefs)) {
      _boundPreferencesState?.removeListener(_syncAlertPreferences);
      _boundPreferencesState = nextPrefs;
      _boundPreferencesState?.addListener(_syncAlertPreferences);
      _syncAlertPreferences();
    }
  }

  RoutingService _createLiveRoutingService() {
    try {
      return ServerpodRoutingService.fromClient(client: app_client.client);
    } on Error {
      return _UnconfiguredRoutingService();
    }
  }

  DestinationSearchService _createLiveDestinationSearchService() {
    try {
      return ServerpodDestinationSearchService.fromClient(
        client: app_client.client,
        focusLocationProvider: () {
          final loc = _controller.state.location;
          if (loc == null || !loc.hasValidCoordinates) {
            return null;
          }
          return GeoCoordinate(
            latitude: loc.latitude,
            longitude: loc.longitude,
          );
        },
      );
    } on Error {
      return const UnconfiguredDestinationSearchService();
    }
  }

  void _syncAlertPreferences() {
    final draft = _boundPreferencesState?.value.current;
    if (draft == null) {
      return;
    }
    _controller.updateAlertPreferences(
      audioAlertsEnabled: draft.audioAlertsEnabled,
      hapticAlertsEnabled: draft.hapticAlertsEnabled,
      visualAlertsEnabled: draft.visualAlertsEnabled,
      sensoryFriendlyMode: draft.sensoryFriendlyMode,
    );
    _navigationController?.updateAudioAlertsEnabled(draft.audioAlertsEnabled);
  }

  Future<void> _readStatusAloud(EnvironmentalState state) async {
    final coordinator = _speechCoordinator;
    if (coordinator == null) {
      return;
    }
    setState(() {
      _isSpeakingStatus = true;
      _speechNotice = null;
    });
    final outcome = await speakEnvironmentalStatus(
      coordinator: coordinator,
      state: state,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _isSpeakingStatus = false;
      _speechNotice = switch (outcome) {
        SpeechOutcome.completed ||
        SpeechOutcome.cancelled ||
        SpeechOutcome.skippedEmpty => null,
        SpeechOutcome.skippedBusy =>
          'Another announcement is active right now. Try again shortly.',
        SpeechOutcome.skippedInactiveModule =>
          'Switch back to this tab to hear environmental updates.',
        SpeechOutcome.unavailable =>
          'Speech output is unavailable on this device or browser.',
      };
    });
  }

  Future<void> _stopStatusSpeech() async {
    final coordinator = _speechCoordinator;
    if (coordinator == null) {
      return;
    }
    await coordinator.stopForOwner(SpeechOwner.environmental);
    if (mounted) {
      setState(() {
        _isSpeakingStatus = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      if (widget.useLiveServices) {
        final location = GeolocatorLocationService();
        _locationServiceForNav = location;
        _ownedOpenMeteo = OpenMeteoWeatherService();
        _ownedController = EnvironmentalController(
          locationService: location,
          weatherService: _ownedOpenMeteo!,
          motionSensorService: SensorsPlusMotionService(),
        );
      } else {
        final location = MockLocationService();
        _locationServiceForNav = location;
        _ownedController = EnvironmentalController(
          locationService: location,
          weatherService: MockWeatherService(),
          motionSensorService: MockMotionSensorService(),
        );
      }
    }
    _controller.refresh();
  }

  @override
  void dispose() {
    _boundPreferencesState?.removeListener(_syncAlertPreferences);
    _ownedNavigationController?.dispose();
    _speechCoordinator?.stopForOwner(SpeechOwner.environmental);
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
        title: Text(
          widget.visualNavigationOnly ? 'Visual Navigation' : 'Environmental',
        ),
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
                final maxWidth = isWide ? 1040.0 : 580.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(a11y.pagePadding),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildDashboardHeader(
                            state: state,
                            a11y: a11y,
                            textTheme: textTheme,
                            colors: colors,
                          ),
                          SizedBox(height: a11y.sectionSpacing),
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
                          if (!widget.visualNavigationOnly) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              'Live weather integration powered by ${OpenMeteoWeatherService.attributionText}.',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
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

  Widget _buildDashboardHeader({
    required EnvironmentalState state,
    required AccessibilityThemeExtension a11y,
    required TextTheme textTheme,
    required ColorScheme colors,
  }) {
    final (
      String statusLabel,
      IconData icon,
      Color bg,
      Color fg,
    ) = switch (state.permissionState) {
      LocationPermissionState.granted => (
        state.location != null ? 'GPS Ready' : 'Acquiring GPS',
        Icons.my_location_outlined,
        a11y.successSoft,
        a11y.success,
      ),
      LocationPermissionState.serviceDisabled => (
        'GPS Off',
        Icons.gps_off_outlined,
        a11y.accentSoft,
        colors.onSurface,
      ),
      LocationPermissionState.denied ||
      LocationPermissionState.deniedForever => (
        'Permission Needed',
        Icons.location_off_outlined,
        colors.errorContainer,
        colors.onErrorContainer,
      ),
      LocationPermissionState.unavailable => (
        'GPS Unavailable',
        Icons.public_off_outlined,
        a11y.secondarySurface,
        colors.onSurfaceVariant,
      ),
    };

    return Wrap(
      spacing: 12,
      runSpacing: 10,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SamanvayaEyebrow(
                widget.visualNavigationOnly
                    ? 'VISUAL GPS & NAVIGATION'
                    : 'GPS & ENVIRONMENTAL ACCESSIBILITY',
              ),
              const SizedBox(height: 6),
              Text(
                widget.visualNavigationOnly
                    ? 'Visual Navigation'
                    : 'Location & Weather',
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                widget.visualNavigationOnly
                    ? 'Foreground GPS, interactive map, walking and wheelchair '
                          'routes, visual turn-by-turn directions, and vibration cues.'
                    : 'Foreground GPS status, Open-Meteo conditions, deterministic '
                          'advisories, and accessible voice readout.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SamanvayaStatusPill(
          label: statusLabel,
          icon: icon,
          backgroundColor: bg,
          foregroundColor: fg,
          borderColor: a11y.highContrast
              ? colors.onSurface
              : fg.withValues(alpha: 0.3),
        ),
      ],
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
                const SamanvayaEyebrow('ENVIRONMENT'),
                const SizedBox(height: 4),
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
              onRequestPermission: _controller.requestLocationAndRefresh,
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
              onRequestPermission: _controller.requestLocationAndRefresh,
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

        final locationCard = LocationStatusCard(
          permissionState: state.permissionState,
          location: state.location,
          onRequestPermission: _controller.requestLocationAndRefresh,
          onOpenLocationSettings: _openLocationSettings,
          onOpenAppSettings: _openAppSettings,
        );
        final guidancePanel = GpsGuidancePanel(
          state: state,
          isSpeaking: _isSpeakingStatus,
          hasSpeechCoordinator: _speechCoordinator != null,
          speechNotice: _speechNotice,
          onReadStatusAloud: () => _readStatusAloud(state),
          onStopSpeech: _stopStatusSpeech,
          onRefresh: _controller.refresh,
          mapTileProvider: widget.mapTileProvider,
          navigationController: _navigationController,
          onUseCurrentLocation: () async {
            await _navigationController?.useCurrentLocationAsSource(
              knownLocation: state.location,
            );
          },
          visualNavigationOnly: widget.visualNavigationOnly,
        );
        final weatherCard = (!widget.visualNavigationOnly && report != null)
            ? WeatherSummaryCard(
                report: report,
                providerLabel: _controller.weatherProviderLabel,
                attributionText: _controller.weatherAttributionText,
                staleNotice: state.errorMessage,
              )
            : null;
        final motionTile = MotionStatusTile(
          status: state.motionStatus,
          snapshot: state.motion,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (widget.visualNavigationOnly) ...<Widget>[
              locationCard,
              SizedBox(height: a11y.itemSpacing),
              guidancePanel,
            ] else if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        locationCard,
                        SizedBox(height: a11y.itemSpacing),
                        guidancePanel,
                      ],
                    ),
                  ),
                  SizedBox(width: a11y.itemSpacing),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (weatherCard != null) ...<Widget>[
                          weatherCard,
                          SizedBox(height: a11y.itemSpacing),
                        ],
                        motionTile,
                      ],
                    ),
                  ),
                ],
              )
            else ...<Widget>[
              locationCard,
              if (weatherCard != null) ...<Widget>[
                SizedBox(height: a11y.itemSpacing),
                weatherCard,
              ],
              SizedBox(height: a11y.itemSpacing),
              guidancePanel,
              SizedBox(height: a11y.itemSpacing),
              motionTile,
            ],
            SizedBox(height: a11y.sectionSpacing),
            const SamanvayaSectionHeader(
              eyebrow: 'DETERMINISTIC RULES',
              title: 'Advisories',
            ),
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
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: a11y.successSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: a11y.highContrast
                                  ? colors.onSurface
                                  : a11y.success.withValues(alpha: 0.35),
                              width: a11y.borderWidth,
                            ),
                          ),
                          child: Icon(
                            Icons.check_circle_outline,
                            size: 20,
                            color: a11y.success,
                          ),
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
          const SamanvayaEyebrow('DEMO CONTROLS'),
          const SizedBox(height: 6),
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

class _UnconfiguredRoutingService implements RoutingService {
  @override
  Future<ComputedRoute> computeRoute({
    required GeoCoordinate origin,
    required GeoCoordinate destination,
    required RoutingMode mode,
    String language = 'en',
  }) async {
    throw const RoutingUnavailableError(
      reason: 'unconfigured',
      message:
          'Routing server client is not initialized yet. Launch the full app '
          'or use mock preview mode to test routing.',
    );
  }
}
