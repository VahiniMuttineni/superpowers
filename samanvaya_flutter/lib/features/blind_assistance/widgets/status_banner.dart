// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../blind_assistance_design_tokens.dart';
import '../models/blind_assistance_models.dart';

/// Calm editorial status banner displaying honest live/hybrid/demo badges,
/// muted-alerts warnings, and active spoken/visual alert strips.
class StatusBanner extends StatelessWidget {
  const StatusBanner({super.key, required this.state, this.onRetry});

  final BlindAssistanceState state;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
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
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: t.accentSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: t.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(
                      state.isHybridMode
                          ? Icons.sensors_outlined
                          : Icons.science_outlined,
                      size: 18,
                      color: t.accentInk,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      state.isHybridMode
                          ? 'HYBRID MODE — '
                                '${state.isCameraSimulated ? 'Simulated camera' : 'Live camera'} & '
                                '${state.isAudioSimulated ? 'Simulated audio' : 'Live TTS audio'} · '
                                'Simulated OCR/detections (native ML runs on Android/iOS)'
                          : 'DEMO MODE — Simulated camera, detections & OCR '
                                '(real camera/ML plugins pending native device)',
                      style: textTheme.bodySmall?.copyWith(
                        color: t.accentInk,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (state.allAlertsDisabled) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: t.dangerSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: t.dangerBorder),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 18,
                    color: t.danger,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'All alert channels (audio, haptic, visual) are currently '
                      'turned off in Preferences.',
                      style: textTheme.bodySmall?.copyWith(
                        color: t.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (state.activeAlert != null && state.visualAlertsEnabled) ...[
            const SizedBox(height: 10),
            _VisualAlertStrip(alert: state.activeAlert!),
          ],
          if (state.statusMessage != null &&
              state.loadState == FeatureLoadState.success) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: t.success,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    state.statusMessage!,
                    style: textTheme.bodySmall?.copyWith(
                      color: t.secondaryText,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _semanticSummary() {
    final parts = <String>[];
    if (state.isDemoMode) {
      parts.add(
        state.isHybridMode
            ? 'Hybrid mode: live camera and audio with simulated detections and OCR.'
            : 'Demo mode with simulated outputs.',
      );
    }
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
    final t = SamanvayaDesignTokens.of(context);
    final isUrgent = alert.severity == HapticPattern.urgent;
    final bg = isUrgent ? t.dangerSoft : t.successSoft;
    final border = isUrgent ? t.dangerBorder : t.successBorder;
    final fg = isUrgent ? t.danger : t.success;
    final icon = isUrgent
        ? Icons.warning_amber_rounded
        : Icons.campaign_outlined;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EditorialEyebrow(
                  isUrgent ? 'Active alert' : 'Announcement',
                  color: fg,
                ),
                const SizedBox(height: 2),
                Text(
                  alert.message,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
