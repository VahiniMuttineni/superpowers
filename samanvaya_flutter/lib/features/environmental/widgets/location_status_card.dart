// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../models/location_models.dart';

/// Displays foreground location status and ephemeral coordinates.
class LocationStatusCard extends StatelessWidget {
  const LocationStatusCard({
    super.key,
    required this.permissionState,
    this.location,
  });

  final LocationPermissionState permissionState;
  final LocationSnapshot? location;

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
        'Enable location permission in device settings to continue.',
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
