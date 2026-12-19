// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/location_models.dart';

/// Displays foreground location status, structured ephemeral coordinates, and
/// accessible recovery actions to open OS location or app settings.
class LocationStatusCard extends StatelessWidget {
  const LocationStatusCard({
    super.key,
    required this.permissionState,
    this.location,
    this.onRequestPermission,
    this.onOpenLocationSettings,
    this.onOpenAppSettings,
  });

  final LocationPermissionState permissionState;
  final LocationSnapshot? location;
  final VoidCallback? onRequestPermission;
  final VoidCallback? onOpenLocationSettings;
  final VoidCallback? onOpenAppSettings;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);

    final (
      IconData icon,
      String statusLabel,
      String pillLabel,
      String detail,
      Color badgeBg,
      Color badgeFg,
      Color badgeBorder,
    ) = switch (permissionState) {
      LocationPermissionState.granted => (
        Icons.location_on_outlined,
        'Location ready',
        location != null ? 'GPS active' : 'Acquiring',
        location == null
            ? 'Waiting for an ephemeral location reading.'
            : 'Coordinates: ${location!.latitude.toStringAsFixed(4)}, ${location!.longitude.toStringAsFixed(4)}'
                  '${location!.accuracyMeters != null ? ' (±${location!.accuracyMeters!.toStringAsFixed(0)} m)' : ''}',
        a11y.successSoft,
        a11y.success,
        a11y.success.withValues(alpha: 0.35),
      ),
      LocationPermissionState.denied => (
        Icons.location_off_outlined,
        'Permission denied',
        'Action needed',
        'Grant foreground location access to view local weather.',
        colors.errorContainer,
        colors.onErrorContainer,
        colors.error.withValues(alpha: 0.35),
      ),
      LocationPermissionState.deniedForever => (
        Icons.location_off_outlined,
        'Permission blocked',
        'Blocked',
        'Enable location permission in app settings to continue.',
        colors.errorContainer,
        colors.onErrorContainer,
        colors.error.withValues(alpha: 0.35),
      ),
      LocationPermissionState.serviceDisabled => (
        Icons.gps_off_outlined,
        'Location disabled',
        'GPS off',
        'Turn on device location services and retry.',
        a11y.accentSoft,
        colors.onSurface,
        a11y.accent.withValues(alpha: 0.45),
      ),
      LocationPermissionState.unavailable => (
        Icons.public_off_outlined,
        'Location unavailable',
        'Unavailable',
        'Foreground location is unavailable on this device or browser.',
        a11y.secondarySurface,
        colors.onSurfaceVariant,
        a11y.subtleBorder,
      ),
    };

    final showRequestPermissionButton =
        permissionState == LocationPermissionState.denied &&
        onRequestPermission != null;
    final showLocationSettingsButton =
        permissionState == LocationPermissionState.serviceDisabled &&
        onOpenLocationSettings != null;
    final showAppSettingsButton =
        permissionState == LocationPermissionState.deniedForever &&
        onOpenAppSettings != null;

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
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ExcludeSemantics(
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: a11y.secondarySurface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: a11y.highContrast
                                ? colors.onSurface
                                : a11y.subtleBorder,
                            width: a11y.borderWidth,
                          ),
                        ),
                        child: Icon(icon, size: 22, color: colors.onSurface),
                      ),
                    ),
                    SizedBox(width: a11y.itemSpacing),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const SamanvayaEyebrow('CURRENT LOCATION · GPS'),
                          const SizedBox(height: 2),
                          Text(statusLabel, style: textTheme.titleLarge),
                        ],
                      ),
                    ),
                  ],
                ),
                SamanvayaStatusPill(
                  label: pillLabel,
                  icon: icon,
                  backgroundColor: badgeBg,
                  foregroundColor: badgeFg,
                  borderColor: a11y.highContrast
                      ? colors.onSurface
                      : badgeBorder,
                ),
              ],
            ),
            SizedBox(height: a11y.itemSpacing),
            if (permissionState == LocationPermissionState.granted &&
                location != null) ...<Widget>[
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <Widget>[
                  _CoordinateMetric(
                    label: 'LATITUDE',
                    value: location!.latitude.toStringAsFixed(4),
                  ),
                  _CoordinateMetric(
                    label: 'LONGITUDE',
                    value: location!.longitude.toStringAsFixed(4),
                  ),
                  if (location!.accuracyMeters != null)
                    _CoordinateMetric(
                      label: 'ACCURACY',
                      value:
                          '±${location!.accuracyMeters!.toStringAsFixed(0)} m',
                    ),
                ],
              ),
              SizedBox(height: a11y.itemSpacing),
            ],
            Text(detail, style: textTheme.bodyMedium),
            if (showRequestPermissionButton ||
                showLocationSettingsButton ||
                showAppSettingsButton) ...<Widget>[
              SizedBox(height: a11y.itemSpacing),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: <Widget>[
                  if (showRequestPermissionButton)
                    FilledButton.icon(
                      key: const Key('request_location_permission_button'),
                      style: FilledButton.styleFrom(
                        minimumSize: Size(180, a11y.minTouchTarget),
                      ),
                      onPressed: onRequestPermission,
                      icon: const Icon(Icons.my_location),
                      label: const Text('Allow location access'),
                    ),
                  if (showLocationSettingsButton)
                    FilledButton.icon(
                      key: const Key('open_location_settings_button'),
                      style: FilledButton.styleFrom(
                        minimumSize: Size(160, a11y.minTouchTarget),
                      ),
                      onPressed: onOpenLocationSettings,
                      icon: const Icon(Icons.location_searching),
                      label: const Text('Open location settings'),
                    ),
                  if (showAppSettingsButton)
                    FilledButton.icon(
                      key: const Key('open_app_settings_button'),
                      style: FilledButton.styleFrom(
                        minimumSize: Size(160, a11y.minTouchTarget),
                      ),
                      onPressed: onOpenAppSettings,
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Open app settings'),
                    ),
                ],
              ),
            ],
            if (!a11y.simplifiedLayout) ...<Widget>[
              SizedBox(height: a11y.itemSpacing),
              Text(
                'Ephemeral in-memory only · location history is never stored.',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CoordinateMetric extends StatelessWidget {
  const _CoordinateMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: a11y.secondarySurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: a11y.highContrast ? colors.onSurface : a11y.subtleBorder,
          width: a11y.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SamanvayaEyebrow(label),
          const SizedBox(height: 2),
          Text(
            value,
            style: textTheme.titleMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
