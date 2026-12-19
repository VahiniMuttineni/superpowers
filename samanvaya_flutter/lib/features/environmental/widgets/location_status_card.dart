// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../models/location_models.dart';

/// Displays foreground location status, ephemeral coordinates, and optional
/// recovery actions to open OS location or app settings.
class LocationStatusCard extends StatelessWidget {
  const LocationStatusCard({
    super.key,
    required this.permissionState,
    this.location,
    this.onOpenLocationSettings,
    this.onOpenAppSettings,
  });

  final LocationPermissionState permissionState;
  final LocationSnapshot? location;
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
      String detail,
    ) = switch (permissionState) {
      LocationPermissionState.granted => (
        Icons.location_on_outlined,
        'Location ready',
        location == null
            ? 'Waiting for an ephemeral location reading.'
            : 'Coordinates: ${location!.latitude.toStringAsFixed(4)}, ${location!.longitude.toStringAsFixed(4)}'
                  '${location!.accuracyMeters != null ? ' (±${location!.accuracyMeters!.toStringAsFixed(0)} m)' : ''}',
      ),
      LocationPermissionState.denied => (
        Icons.location_off_outlined,
        'Permission denied',
        'Grant foreground location access to view local weather.',
      ),
      LocationPermissionState.deniedForever => (
        Icons.location_off_outlined,
        'Permission blocked',
        'Enable location permission in app settings to continue.',
      ),
      LocationPermissionState.serviceDisabled => (
        Icons.gps_off_outlined,
        'Location disabled',
        'Turn on device location services and retry.',
      ),
      LocationPermissionState.unavailable => (
        Icons.public_off_outlined,
        'Location unavailable',
        'Foreground location is unavailable on this device or browser.',
      ),
    };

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
            Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: Icon(icon, size: 24, color: colors.primary),
                ),
                SizedBox(width: a11y.itemSpacing),
                Expanded(
                  child: Text(statusLabel, style: textTheme.titleMedium),
                ),
              ],
            ),
            SizedBox(height: a11y.itemSpacing / 2),
            Text(detail, style: textTheme.bodyMedium),
            if (showLocationSettingsButton ||
                showAppSettingsButton) ...<Widget>[
              SizedBox(height: a11y.itemSpacing),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  if (showLocationSettingsButton)
                    OutlinedButton.icon(
                      key: const Key('open_location_settings_button'),
                      onPressed: onOpenLocationSettings,
                      icon: const Icon(Icons.location_searching),
                      label: const Text('Open location settings'),
                    ),
                  if (showAppSettingsButton)
                    OutlinedButton.icon(
                      key: const Key('open_app_settings_button'),
                      onPressed: onOpenAppSettings,
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Open app settings'),
                    ),
                ],
              ),
            ],
            if (!a11y.simplifiedLayout) ...<Widget>[
              SizedBox(height: a11y.itemSpacing / 2),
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
