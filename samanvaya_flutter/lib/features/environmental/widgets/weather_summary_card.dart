// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/weather_models.dart';

/// Displays current weather conditions inside Samanvaya's signature dark
/// espresso hero panel with explicit fresh/stale pills and Open-Meteo
/// CC BY 4.0 attribution.
class WeatherSummaryCard extends StatelessWidget {
  const WeatherSummaryCard({
    super.key,
    required this.report,
    this.providerLabel = 'mock provider',
    this.attributionText,
    this.staleNotice,
  });

  final WeatherReport report;

  /// Short provider descriptor shown beside the observation timestamp.
  final String providerLabel;

  /// Required license attribution text (e.g., Open-Meteo CC BY 4.0).
  final String? attributionText;

  /// Optional explanation when displaying cached fallback data offline.
  final String? staleNotice;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);
    final icon = _iconForCondition(report.conditionCode);

    return SamanvayaHeroPanel(
      eyebrow: 'Weather & climate',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: a11y.onHeroSurface.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, size: 30, color: a11y.onHeroSurface),
                ),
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
                        style: textTheme.displaySmall?.copyWith(
                          color: a11y.onHeroSurface,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      report.summary,
                      style: textTheme.titleMedium?.copyWith(
                        color: a11y.onHeroMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: a11y.itemSpacing),
          if (report.isStale)
            Semantics(
              label: 'Cached weather data may be outdated',
              child: SamanvayaStatusPill(
                label: 'Cached / stale',
                icon: Icons.history,
                backgroundColor: a11y.accent.withValues(alpha: 0.2),
                foregroundColor: a11y.onHeroSurface,
                borderColor: a11y.accent.withValues(alpha: 0.55),
              ),
            )
          else
            Semantics(
              label: 'Fresh weather observation',
              child: SamanvayaStatusPill(
                label: 'Fresh',
                icon: Icons.check_circle_outline,
                backgroundColor: a11y.success.withValues(alpha: 0.26),
                foregroundColor: a11y.onHeroSurface,
                borderColor: a11y.success.withValues(alpha: 0.55),
              ),
            ),
          if (report.isStale && staleNotice != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              staleNotice!,
              style: textTheme.bodySmall?.copyWith(color: a11y.onHeroMuted),
            ),
          ],
          if (!a11y.simplifiedLayout &&
              (report.humidityPercent != null ||
                  report.windSpeedKph != null)) ...<Widget>[
            SizedBox(height: a11y.itemSpacing + 4),
            Divider(
              color: a11y.onHeroSurface.withValues(alpha: 0.14),
              thickness: 1,
            ),
            SizedBox(height: a11y.itemSpacing),
            Wrap(
              spacing: a11y.sectionSpacing,
              runSpacing: 12,
              children: <Widget>[
                if (report.humidityPercent != null)
                  _HeroMetric(
                    icon: Icons.water_drop_outlined,
                    label: 'Humidity ${report.humidityPercent}%',
                    valueLabel: 'HUMIDITY',
                  ),
                if (report.windSpeedKph != null)
                  _HeroMetric(
                    icon: Icons.air_outlined,
                    label:
                        'Wind ${report.windSpeedKph!.toStringAsFixed(0)} km/h',
                    valueLabel: 'WIND',
                  ),
              ],
            ),
          ],
          SizedBox(height: a11y.itemSpacing + 2),
          Text(
            'Observed ${_formatTime(report.observedAt)} UTC · $providerLabel',
            style: textTheme.bodySmall?.copyWith(color: a11y.onHeroMuted),
          ),
          if (attributionText != null &&
              attributionText!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Semantics(
              label: attributionText,
              child: Text(
                attributionText!,
                style: textTheme.bodySmall?.copyWith(color: a11y.onHeroMuted),
              ),
            ),
          ],
        ],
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

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.icon,
    required this.label,
    required this.valueLabel,
  });

  final IconData icon;
  final String label;
  final String valueLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ExcludeSemantics(
          child: Icon(icon, size: 18, color: a11y.onHeroMuted),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                valueLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: a11y.onHeroMuted,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                label,
                style: textTheme.bodyMedium?.copyWith(
                  color: a11y.onHeroSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
