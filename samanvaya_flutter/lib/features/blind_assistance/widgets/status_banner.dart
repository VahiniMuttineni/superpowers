// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/blind_assistance_models.dart';

/// Displays demo/simulated transparency badge, alert preference summary,
/// and approximate-proximity safety notice.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.state,
    this.onRetry,
  });

  final BlindAssistanceState state;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      liveRegion: true,
      label: _semanticSummary(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.isDemoMode)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.tertiary),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.science_outlined,
                    color: scheme.onTertiaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'DEMO MODE — Simulated camera, detections & OCR '
                      '(real camera/ML plugins pending Member 1 approval)',
                      style: textTheme.labelLarge?.copyWith(
                        color: scheme.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (state.allAlertsDisabled) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.error),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    color: scheme.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'All alert channels (audio, haptic, visual) are currently '
                      'turned off in Preferences.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (state.activeAlert != null && state.visualAlertsEnabled) ...[
            const SizedBox(height: 8),
            _VisualAlertStrip(alert: state.activeAlert!),
          ],
          if (state.statusMessage != null &&
              state.loadState == FeatureLoadState.success) ...[
            const SizedBox(height: 8),
            Text(
              state.statusMessage!,
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          if (state.loadState == FeatureLoadState.error && onRetry != null) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry Camera'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _semanticSummary() {
    final parts = <String>[];
    if (state.isDemoMode) parts.add('Demo mode with simulated outputs.');
    if (state.activeAlert != null) parts.add(state.activeAlert!.message);
    if (state.statusMessage != null) parts.add(state.statusMessage!);
    return parts.join(' ');
  }
}

class _VisualAlertStrip extends StatelessWidget {
  const _VisualAlertStrip({required this.alert});

  final VisualAlertBanner alert;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUrgent = alert.severity == HapticPattern.urgent;
    final bg = isUrgent ? scheme.errorContainer : scheme.primaryContainer;
    final fg = isUrgent ? scheme.onErrorContainer : scheme.onPrimaryContainer;
    final icon = isUrgent
        ? Icons.warning_amber_rounded
        : Icons.campaign_outlined;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withValues(alpha: 0.45), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              alert.message,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
