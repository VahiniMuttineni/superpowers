// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../models/weather_models.dart';

/// Displays current weather conditions with explicit stale-cache labeling.
class WeatherSummaryCard extends StatelessWidget {
  const WeatherSummaryCard({super.key, required this.report});

  final WeatherReport report;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);
    final icon = _iconForCondition(report.conditionCode);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(a11y.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ExcludeSemantics(
                  child: Icon(icon, size: 40, color: colors.primary),
                ),
                SizedBox(width: a11y.itemSpacing),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Semantics(
                        label:
                            'Temperature ${report.temperatureC.toStringAsFixed(1)} degrees Celsius',
                        child: Text(
                          '${report.temperatureC.toStringAsFixed(1)} °C',
                          style: textTheme.headlineMedium,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(report.summary, style: textTheme.titleMedium),
                    ],
                  ),
                ),
              ],
            ),
            if (report.isStale) ...<Widget>[
              SizedBox(height: a11y.itemSpacing),
              Semantics(
                label: 'Cached weather data may be outdated',
                child: Chip(
                  avatar: const ExcludeSemantics(
                    child: Icon(Icons.history, size: 16),
                  ),
                  label: const Text('Cached / stale'),
                ),
              ),
            ],
            if (!a11y.simplifiedLayout &&
                (report.humidityPercent != null ||
                    report.windSpeedKph != null)) ...<Widget>[
              SizedBox(height: a11y.itemSpacing),
              Wrap(
                spacing: a11y.itemSpacing,
                runSpacing: 8,
                children: <Widget>[
                  if (report.humidityPercent != null)
                    _MetricPill(
                      icon: Icons.water_drop_outlined,
                      label: 'Humidity ${report.humidityPercent}%',
                    ),
                  if (report.windSpeedKph != null)
                    _MetricPill(
                      icon: Icons.air_outlined,
                      label:
                          'Wind ${report.windSpeedKph!.toStringAsFixed(0)} km/h',
                    ),
                ],
              ),
            ],
            SizedBox(height: a11y.itemSpacing),
            Text(
              'Observed ${_formatTime(report.observedAt)} UTC · mock provider',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _iconForCondition(String code) {
    final normalized = code.toLowerCase();
    if (normalized.contains('thunder') || normalized.contains('storm')) {
      return Icons.thunderstorm_outlined;
    }
    if (normalized.contains('rain')) {
      return Icons.umbrella_outlined;
    }
    if (normalized.contains('hot') || normalized.contains('clear')) {
      return Icons.wb_sunny_outlined;
    }
    if (normalized.contains('cold')) {
      return Icons.ac_unit_outlined;
    }
    return Icons.cloud_outlined;
  }

  static String _formatTime(DateTime timestamp) {
    final utc = timestamp.toUtc();
    final hh = utc.hour.toString().padLeft(2, '0');
    final mm = utc.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ExcludeSemantics(
            child: Icon(icon, size: 18, color: colors.onSurfaceVariant),
          ),
          const SizedBox(width: 6),
          Flexible(child: Text(label, style: textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
