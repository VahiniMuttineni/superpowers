// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../models/environmental_state.dart';
import '../models/motion_snapshot.dart';

/// Displays optional motion sensor status with clear `unavailable` fallback.
class MotionStatusTile extends StatelessWidget {
  const MotionStatusTile({
    super.key,
    required this.status,
    this.snapshot,
  });

  final MotionSensorStatus status;
  final MotionSnapshot? snapshot;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);

    final (IconData icon, String title, String subtitle) = switch (status) {
      MotionSensorStatus.checking => (
        Icons.sensors_outlined,
        'Motion sensor',
        'Checking sensor availability…',
      ),
      MotionSensorStatus.active => (
        snapshot?.isMoving == true
            ? Icons.directions_walk_outlined
            : Icons.accessibility_new_outlined,
        snapshot?.isMoving == true ? 'Device moving' : 'Device stationary',
        snapshot == null
            ? 'Waiting for sample…'
            : 'Magnitude: ${snapshot!.accelMagnitude.toStringAsFixed(2)} m/s² (mock)',
      ),
      MotionSensorStatus.unavailable => (
        Icons.sensors_off_outlined,
        'Motion sensor unavailable',
        'Optional sensor is unsupported on this device or browser.',
      ),
      MotionSensorStatus.error => (
        Icons.error_outline,
        'Motion sensor error',
        'Could not read motion data. Weather and alerts remain available.',
      ),
    };

    return Card(
      child: Padding(
        padding: EdgeInsets.all(a11y.cardPadding),
        child: Row(
          children: <Widget>[
            ExcludeSemantics(
              child: Container(
                width: 40,
                height: 40,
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
                child: Icon(icon, size: 20, color: colors.onSurface),
              ),
            ),
            SizedBox(width: a11y.itemSpacing),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'OPTIONAL SENSOR',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      letterSpacing: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(title, style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(subtitle, style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
