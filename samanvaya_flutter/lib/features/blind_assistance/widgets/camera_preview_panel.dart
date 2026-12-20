// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../blind_assistance_design_tokens.dart';
import '../models/blind_assistance_models.dart';

/// Rounded editorial camera viewport supporting live webcam/CameraX video,
/// clearly labeled simulated scenes, and serene loading/error/unavailable states.
class CameraPreviewPanel extends StatelessWidget {
  const CameraPreviewPanel({
    super.key,
    required this.state,
    required this.onRetry,
    this.previewWidget,
  });

  final BlindAssistanceState state;
  final VoidCallback onRetry;
  final Widget? previewWidget;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    final isLiveSuccess =
        state.loadState == FeatureLoadState.success && previewWidget != null;

    final content = switch (state.loadState) {
      FeatureLoadState.loading => _buildCentered(
        context,
        icon: Icons.hourglass_top_rounded,
        eyebrow: 'Initializing',
        title: 'Starting Blind & Visual Assistance',
        subtitle: state.statusMessage ?? 'Preparing camera and sensors…',
        spinner: true,
      ),
      FeatureLoadState.error => _buildCentered(
        context,
        icon: Icons.videocam_off_outlined,
        eyebrow: 'Permission or hardware issue',
        title: 'Camera Unavailable',
        subtitle:
            state.errorMessage ??
            'Could not access the camera. Check permissions and retry.',
        actionLabel: 'Retry',
        onAction: onRetry,
        toneColor: t.danger,
      ),
      FeatureLoadState.unavailable => _buildCentered(
        context,
        icon: Icons.no_photography_outlined,
        eyebrow: 'Platform limitation',
        title: 'Hardware / Plugin Pending',
        subtitle:
            state.unavailableReason ??
            'Live camera and ML plugins are unavailable on this platform.',
      ),
      FeatureLoadState.success => _buildPreview(context),
    };

    return Semantics(
      label: _semanticLabel(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        constraints: BoxConstraints(minHeight: isLiveSuccess ? 300 : 250),
        width: double.infinity,
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: state.isScanning ? t.accent : t.border,
            width: state.isScanning ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }

  Widget _buildPreview(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final frame = state.latestFrame;
    final isSimulatedCamera =
        state.isCameraSimulated ||
        (previewWidget == null && (frame?.isSimulated ?? state.isDemoMode));
    final hasLive = previewWidget != null;
    final isCameraOff =
        !hasLive &&
        !state.isCameraSimulated &&
        state.cameraStatus == CameraStatus.uninitialized;

    return Stack(
      children: [
        if (hasLive) Positioned.fill(child: previewWidget!),
        if (hasLive)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFF224234).withValues(alpha: 0.52),
                      Colors.transparent,
                      const Color(0xFF224234).withValues(alpha: 0.62),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  _StatusPill(
                    icon: isCameraOff
                        ? Icons.videocam_off_outlined
                        : (isSimulatedCamera
                              ? Icons.science_outlined
                              : Icons.videocam_outlined),
                    label: isCameraOff
                        ? 'CAMERA OFF'
                        : (isSimulatedCamera
                              ? 'SIMULATED PREVIEW'
                              : 'LIVE CAMERA'),
                    background: isCameraOff
                        ? t.secondaryBackground
                        : (isSimulatedCamera
                              ? (hasLive
                                    ? const Color(0xFF224234).withValues(
                                        alpha: 0.80,
                                      )
                                    : t.accentSoft)
                              : (hasLive
                                    ? const Color(0xFF224234).withValues(
                                        alpha: 0.84,
                                      )
                                    : t.successSoft)),
                    foreground: hasLive
                        ? const Color(0xFFFFFFFF)
                        : (isCameraOff
                              ? t.primaryText
                              : (isSimulatedCamera ? t.accentInk : t.success)),
                    borderColor: hasLive
                        ? Colors.white.withValues(alpha: 0.25)
                        : (isCameraOff || isSimulatedCamera
                              ? t.border
                              : t.successBorder),
                    dotColor: isCameraOff
                        ? t.secondaryText
                        : (isSimulatedCamera ? t.accent : t.success),
                  ),
                  _StatusPill(
                    icon: state.isScanning
                        ? Icons.radar_rounded
                        : Icons.pause_circle_outline,
                    label: state.isScanning ? 'SCANNING' : 'PAUSED',
                    background: state.isScanning
                        ? t.primaryButton
                        : (hasLive
                              ? const Color(0xFF224234).withValues(alpha: 0.76)
                              : t.secondaryBackground),
                    foreground: state.isScanning
                        ? t.primaryButtonText
                        : (hasLive ? const Color(0xFFFFFFFF) : t.primaryText),
                    borderColor: state.isScanning
                        ? t.primaryButton
                        : (hasLive
                              ? Colors.white.withValues(alpha: 0.25)
                              : t.border),
                  ),
                ],
              ),
              SizedBox(height: hasLive ? 148 : 34),
              if (!hasLive)
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: t.secondaryBackground,
                          shape: BoxShape.circle,
                          border: Border.all(color: t.border),
                        ),
                        child: Icon(
                          isCameraOff
                              ? Icons.videocam_off_outlined
                              : (state.mode ==
                                        BlindAssistanceMode.detectSurroundings
                                    ? Icons.visibility_outlined
                                    : Icons.document_scanner_outlined),
                          size: 28,
                          color: t.primaryText,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        isCameraOff
                            ? 'Camera paused — hardware turned off'
                            : (frame?.sceneLabel ??
                                  (state.mode ==
                                          BlindAssistanceMode.detectSurroundings
                                      ? 'Point camera forward to detect objects & people'
                                      : 'Center text or signboard inside the frame')),
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          color: t.primaryText,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isCameraOff
                            ? 'Tap "Start Live Scan" or "Turn On Camera" to resume.'
                            : (isSimulatedCamera
                                  ? 'In-memory synthetic scene for offline review.'
                                  : 'Frames stay ephemeral in memory.'),
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: t.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              SizedBox(height: hasLive ? 16 : 34),
              if (state.mode == BlindAssistanceMode.detectSurroundings)
                Row(
                  children: [
                    Expanded(
                      child: _ZoneMarker(label: 'LEFT', onVideo: hasLive),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ZoneMarker(label: 'CENTER', onVideo: hasLive),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ZoneMarker(label: 'RIGHT', onVideo: hasLive),
                    ),
                  ],
                )
              else
                Center(
                  child: Text(
                    'Frames are processed in memory and never saved.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: hasLive ? const Color(0xFFFFFFFF) : t.eyebrowText,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCentered(
    BuildContext context, {
    required IconData icon,
    required String eyebrow,
    required String title,
    required String subtitle,
    bool spinner = false,
    String? actionLabel,
    VoidCallback? onAction,
    Color? toneColor,
  }) {
    final t = SamanvayaDesignTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final fg = toneColor ?? t.secondaryText;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (spinner)
            SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: t.accent,
              ),
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: t.secondaryBackground,
                shape: BoxShape.circle,
                border: Border.all(color: t.border),
              ),
              child: Icon(icon, size: 26, color: fg),
            ),
          const SizedBox(height: 14),
          EditorialEyebrow(eyebrow, color: toneColor),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: t.primaryText,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: t.secondaryText,
              height: 1.4,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh, size: 18),
              label: Text(actionLabel),
              style: FilledButton.styleFrom(
                backgroundColor: t.primaryButton,
                foregroundColor: t.primaryButtonText,
                shape: const StadiumBorder(),
                minimumSize: const Size(160, 48),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _semanticLabel() {
    return switch (state.loadState) {
      FeatureLoadState.loading => 'Camera preview loading.',
      FeatureLoadState.error =>
        'Camera preview error: ${state.errorMessage ?? 'unknown error'}.',
      FeatureLoadState.unavailable =>
        'Camera preview unavailable: ${state.unavailableReason ?? ''}.',
      FeatureLoadState.success =>
        '${state.isCameraSimulated ? 'Simulated demo' : 'Live'} camera preview. '
            '${state.latestFrame?.sceneLabel ?? ''}',
    };
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.borderColor,
    this.dotColor,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color borderColor;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ] else ...[
            Icon(icon, size: 14, color: foreground),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneMarker extends StatelessWidget {
  const _ZoneMarker({required this.label, this.onVideo = false});

  final String label;
  final bool onVideo;

  @override
  Widget build(BuildContext context) {
    final t = SamanvayaDesignTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: onVideo ? Colors.white.withValues(alpha: 0.45) : t.border,
        ),
        color: onVideo
            ? const Color(0xFF224234).withValues(alpha: 0.60)
            : t.secondaryBackground,
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: onVideo ? const Color(0xFFFFFFFF) : t.eyebrowText,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}
