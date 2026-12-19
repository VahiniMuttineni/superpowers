import 'environmental_alert.dart';
import 'location_models.dart';
import 'motion_snapshot.dart';
import 'weather_models.dart';

/// Common four-state convention shared across Samanvaya feature modules.
enum EnvironmentalStatus { loading, success, error, unavailable }

/// Explicit availability status for the optional motion sensor stream.
enum MotionSensorStatus { checking, active, unavailable, error }

/// Immutable UI state exposed by `EnvironmentalController`.
class EnvironmentalState {
  const EnvironmentalState({
    this.status = EnvironmentalStatus.loading,
    this.permissionState = LocationPermissionState.granted,
    this.location,
    this.weather,
    this.alerts = const <EnvironmentalAlert>[],
    this.motionStatus = MotionSensorStatus.checking,
    this.motion,
    this.errorMessage,
    this.unavailableMessage,
    this.audioAlertsEnabled = true,
    this.hapticAlertsEnabled = true,
    this.visualAlertsEnabled = true,
    this.sensoryFriendlyMode = false,
  });

  final EnvironmentalStatus status;
  final LocationPermissionState permissionState;
  final LocationSnapshot? location;
  final WeatherReport? weather;
  final List<EnvironmentalAlert> alerts;
  final MotionSensorStatus motionStatus;
  final MotionSnapshot? motion;
  final String? errorMessage;
  final String? unavailableMessage;

  // Plain primitive flags (decoupled from Member 1's PreferencesService).
  final bool audioAlertsEnabled;
  final bool hapticAlertsEnabled;
  final bool visualAlertsEnabled;
  final bool sensoryFriendlyMode;

  /// True when all three alert delivery channels are disabled.
  bool get allAlertChannelsDisabled =>
      !audioAlertsEnabled && !hapticAlertsEnabled && !visualAlertsEnabled;

  /// Alerts visible on screen based on `visualAlertsEnabled`.
  List<EnvironmentalAlert> get visibleAlerts =>
      visualAlertsEnabled ? alerts : const <EnvironmentalAlert>[];

  EnvironmentalState copyWith({
    EnvironmentalStatus? status,
    LocationPermissionState? permissionState,
    LocationSnapshot? location,
    bool clearLocation = false,
    WeatherReport? weather,
    bool clearWeather = false,
    List<EnvironmentalAlert>? alerts,
    MotionSensorStatus? motionStatus,
    MotionSnapshot? motion,
    bool clearMotion = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? unavailableMessage,
    bool clearUnavailableMessage = false,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
    bool? sensoryFriendlyMode,
  }) {
    return EnvironmentalState(
      status: status ?? this.status,
      permissionState: permissionState ?? this.permissionState,
      location: clearLocation ? null : (location ?? this.location),
      weather: clearWeather ? null : (weather ?? this.weather),
      alerts: alerts ?? this.alerts,
      motionStatus: motionStatus ?? this.motionStatus,
      motion: clearMotion ? null : (motion ?? this.motion),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      unavailableMessage: clearUnavailableMessage
          ? null
          : (unavailableMessage ?? this.unavailableMessage),
      audioAlertsEnabled: audioAlertsEnabled ?? this.audioAlertsEnabled,
      hapticAlertsEnabled: hapticAlertsEnabled ?? this.hapticAlertsEnabled,
      visualAlertsEnabled: visualAlertsEnabled ?? this.visualAlertsEnabled,
      sensoryFriendlyMode: sensoryFriendlyMode ?? this.sensoryFriendlyMode,
    );
  }
}
