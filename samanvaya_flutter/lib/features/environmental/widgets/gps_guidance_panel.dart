// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../core/services/speech_coordinator.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/environmental_state.dart';
import '../models/location_models.dart';

/// Accessible GPS readiness, voice readout, and honest map/routing status panel.
///
/// Follows the editorial two-part card rhythm without fabricating map tiles,
/// street addresses, destinations, or turn-by-turn routes.
class GpsGuidancePanel extends StatelessWidget {
  const GpsGuidancePanel({
    super.key,
    required this.state,
    this.isSpeaking = false,
    this.hasSpeechCoordinator = false,
    this.speechNotice,
    this.onReadStatusAloud,
    this.onStopSpeech,
    this.onRefresh,
  });

  final EnvironmentalState state;
  final bool isSpeaking;
  final bool hasSpeechCoordinator;
  final String? speechNotice;
  final VoidCallback? onReadStatusAloud;
  final VoidCallback? onStopSpeech;
  final VoidCallback? onRefresh;

  /// Builds a concise, screen-reader- and TTS-friendly summary using only
  /// live/current state values.
  static String buildSpokenSummary(EnvironmentalState state) {
    final buffer = StringBuffer();
    switch (state.permissionState) {
      case LocationPermissionState.granted:
        final loc = state.location;
        if (loc != null) {
          buffer.write(
            'GPS ready at latitude ${loc.latitude.toStringAsFixed(4)}, '
            'longitude ${loc.longitude.toStringAsFixed(4)}. ',
          );
          if (loc.accuracyMeters != null) {
            buffer.write(
              'Accuracy within ${loc.accuracyMeters!.toStringAsFixed(0)} meters. ',
            );
          }
        } else {
          buffer.write('Location permission granted, waiting for a GPS fix. ');
        }
      case LocationPermissionState.denied:
        buffer.write(
          'Location permission is denied. Grant access to read GPS and local weather. ',
        );
      case LocationPermissionState.deniedForever:
        buffer.write(
          'Location permission is blocked. Open app settings to allow location access. ',
        );
      case LocationPermissionState.serviceDisabled:
        buffer.write(
          'Device location services are turned off. Enable GPS and retry. ',
        );
      case LocationPermissionState.unavailable:
        buffer.write(
          'Foreground location is unavailable on this device or browser. ',
        );
    }

    final weather = state.weather;
    if (weather != null) {
      buffer.write(
        'Weather: ${weather.temperatureC.toStringAsFixed(1)} degrees Celsius, '
        '${weather.summary}. ',
      );
      if (weather.isStale) {
        buffer.write('Showing cached weather data. ');
      }
    }

    final alerts = state.visibleAlerts;
    if (!state.visualAlertsEnabled) {
      buffer.write('Visual alerts are currently turned off. ');
    } else if (alerts.isEmpty) {
      buffer.write('No active environmental advisories.');
    } else {
      buffer.write('${alerts.length} active ');
      buffer.write(alerts.length == 1 ? 'advisory: ' : 'advisories: ');
      buffer.write(alerts.map((a) => '${a.title}. ${a.message}').join(' '));
    }

    return buffer.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);
    final loc = state.location;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(a11y.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SamanvayaEyebrow('VOICE & MAP WORKSPACE'),
                    const SizedBox(height: 4),
                    Text('Accessible guidance', style: textTheme.titleLarge),
                  ],
                ),
                SamanvayaStatusPill(
                  label: loc != null ? 'Live GPS fix' : 'Awaiting GPS',
                  icon: loc != null
                      ? Icons.my_location_outlined
                      : Icons.location_searching_outlined,
                  backgroundColor: loc != null
                      ? a11y.successSoft
                      : a11y.secondarySurface,
                  foregroundColor: loc != null
                      ? a11y.success
                      : colors.onSurfaceVariant,
                  borderColor: a11y.highContrast
                      ? colors.onSurface
                      : (loc != null
                            ? a11y.success.withValues(alpha: 0.35)
                            : a11y.subtleBorder),
                ),
              ],
            ),
            SizedBox(height: a11y.itemSpacing),
            _buildVoiceControls(a11y, colors, textTheme),
            SizedBox(height: a11y.sectionSpacing),
            _buildMapIntegrationNotice(a11y, colors, textTheme, loc),
            if (!a11y.simplifiedLayout) ...<Widget>[
              SizedBox(height: a11y.itemSpacing),
              _buildReadinessChecklist(a11y, colors, textTheme),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVoiceControls(
    AccessibilityThemeExtension a11y,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    final canSpeak = hasSpeechCoordinator && onReadStatusAloud != null;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(a11y.itemSpacing + 4),
      decoration: BoxDecoration(
        color: a11y.secondarySurface,
        borderRadius: BorderRadius.circular(a11y.cardRadius - 2),
        border: Border.all(
          color: a11y.highContrast ? colors.onSurface : a11y.subtleBorder,
          width: a11y.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              ExcludeSemantics(
                child: Icon(
                  isSpeaking
                      ? Icons.graphic_eq
                      : Icons.record_voice_over_outlined,
                  size: 20,
                  color: colors.onSurface,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isSpeaking
                      ? 'Reading status aloud…'
                      : 'Voice guidance readout',
                  style: textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            speechNotice ??
                (canSpeak
                    ? 'Speak your current GPS coordinates, weather, and advisories using the shared speech coordinator. Works even when automatic audio alerts are off.'
                    : 'Open this screen inside the main app shell to use the shared speech coordinator for spoken readouts.'),
            style: textTheme.bodySmall?.copyWith(
              color: speechNotice != null
                  ? colors.error
                  : colors.onSurfaceVariant,
            ),
          ),
          SizedBox(height: a11y.itemSpacing),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: <Widget>[
              if (isSpeaking && onStopSpeech != null)
                FilledButton.icon(
                  key: const Key('gps_stop_speech_button'),
                  style: FilledButton.styleFrom(
                    minimumSize: Size(140, a11y.minTouchTarget),
                  ),
                  onPressed: onStopSpeech,
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const Text('Stop readout'),
                )
              else
                FilledButton.icon(
                  key: const Key('gps_read_status_button'),
                  style: FilledButton.styleFrom(
                    minimumSize: Size(140, a11y.minTouchTarget),
                  ),
                  onPressed: canSpeak ? onReadStatusAloud : null,
                  icon: const Icon(Icons.volume_up_outlined),
                  label: const Text('Read status aloud'),
                ),
              if (onRefresh != null)
                OutlinedButton.icon(
                  key: const Key('gps_refresh_button'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size(128, a11y.minTouchTarget),
                  ),
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh GPS'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMapIntegrationNotice(
    AccessibilityThemeExtension a11y,
    ColorScheme colors,
    TextTheme textTheme,
    LocationSnapshot? loc,
  ) {
    return Container(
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: a11y.accentSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: a11y.highContrast
                          ? colors.onSurface
                          : a11y.accent.withValues(alpha: 0.45),
                      width: a11y.borderWidth,
                    ),
                  ),
                  child: Icon(
                    Icons.map_outlined,
                    size: 20,
                    color: colors.onSurface,
                  ),
                ),
              ),
              SizedBox(width: a11y.itemSpacing),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SamanvayaEyebrow('MAP & ROUTING STATUS'),
                    const SizedBox(height: 2),
                    Text(
                      'Interactive map & turn-by-turn routing not yet enabled',
                      style: textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'This build uses real foreground GPS and Open-Meteo weather only. '
            'No map tiles, destination geocoding, or route calculation API is '
            'installed yet—so no simulated map, street address, distance, or ETA '
            'is shown here.',
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (loc != null) ...<Widget>[
            const SizedBox(height: 10),
            SamanvayaStatusPill(
              label:
                  'Anchor: ${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}',
              icon: Icons.pin_drop_outlined,
              backgroundColor: a11y.secondarySurface,
              foregroundColor: colors.onSurface,
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Next step: coordinate with Member 1 to approve map, geocoding, and '
            'routing dependencies in pubspec.yaml before enabling destination '
            'search and Start Navigation.',
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadinessChecklist(
    AccessibilityThemeExtension a11y,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    final items = <(String, bool)>[
      ('Foreground-only GPS (no history stored)', true),
      ('Live weather & deterministic advisories', state.weather != null),
      ('Explicit spoken status readout', hasSpeechCoordinator),
      ('Interactive map & route engine', false),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SamanvayaEyebrow('ACCESSIBILITY READINESS'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items
              .map(
                (entry) => SamanvayaStatusPill(
                  label: entry.$1,
                  icon: entry.$2
                      ? Icons.check_circle_outline
                      : Icons.schedule_outlined,
                  backgroundColor: entry.$2
                      ? a11y.successSoft
                      : a11y.secondarySurface,
                  foregroundColor: entry.$2
                      ? a11y.success
                      : colors.onSurfaceVariant,
                  borderColor: a11y.highContrast
                      ? colors.onSurface
                      : (entry.$2
                            ? a11y.success.withValues(alpha: 0.35)
                            : a11y.subtleBorder),
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }
}

/// Helper to submit an explicit environmental status readout through the
/// shared [SpeechCoordinator] without ever disposing the coordinator.
Future<SpeechOutcome> speakEnvironmentalStatus({
  required SpeechCoordinator coordinator,
  required EnvironmentalState state,
  String? locale,
}) {
  return coordinator.speak(
    SpeechRequest(
      owner: SpeechOwner.environmental,
      priority: SpeechPriority.explicit,
      interrupt: true,
      locale: locale,
      text: GpsGuidancePanel.buildSpokenSummary(state),
    ),
  );
}
