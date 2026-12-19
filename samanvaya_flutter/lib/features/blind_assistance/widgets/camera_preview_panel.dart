// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/blind_assistance_models.dart';

/// Camera preview surface supporting live frames (when bytes exist),
/// clearly labeled simulated scenes (for Chrome/mock mode), and accessible
/// loading/error/unavailable fallbacks.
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
    final scheme = Theme.of(context).colorScheme;
    final content = switch (state.loadState) {
      FeatureLoadState.loading => _buildCentered(
        context,
        icon: Icons.hourglass_top_rounded,
        title: 'Starting Blind & Visual Assistance',
        subtitle: state.statusMessage ?? 'Preparing camera and sensors…',
        spinner: true,
      ),
      FeatureLoadState.error => _buildCentered(
        context,
        icon: Icons.videocam_off_outlined,
        title: 'Camera Unavailable',
        subtitle:
            state.errorMessage ??
            'Could not access the camera. Check permissions and retry.',
        actionLabel: 'Retry',
        onAction: onRetry,
        toneColor: scheme.error,
      ),
      FeatureLoadState.unavailable => _buildCentered(
        context,
        icon: Icons.no_photography_outlined,
        title: 'Hardware / Plugin Pending',
        subtitle:
            state.unavailableReason ??
            'Live camera and ML plugins are unavailable on this platform.',
      ),
      FeatureLoadState.success => _buildPreview(context),
    };

    return Semantics(
      label: _semanticLabel(),
      child: Container(
        constraints: const BoxConstraints(minHeight: 190),
        width: double.infinity,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: state.isScanning ? scheme.primary : scheme.outline,
            width: state.isScanning ? 2.5 : 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: content,
      ),
    );
  }

  Widget _buildPreview(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final frame = state.latestFrame;
    final isSimulatedCamera =
        state.isCameraSimulated ||
        (previewWidget == null && (frame?.isSimulated ?? state.isDemoMode));

    return Stack(
      children: [
        if (previewWidget != null) Positioned.fill(child: previewWidget!),
        if (previewWidget != null)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.45),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.55),
                    ],
                  ),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  _Badge(
                    icon: isSimulatedCamera
                        ? Icons.science_outlined
                        : Icons.videocam_outlined,
                    label: isSimulatedCamera
                        ? 'SIMULATED PREVIEW'
                        : 'LIVE CAMERA',
                    background: isSimulatedCamera
                        ? scheme.tertiaryContainer
                        : scheme.primaryContainer,
                    foreground: isSimulatedCamera
                        ? scheme.onTertiaryContainer
                        : scheme.onPrimaryContainer,
                  ),
                  _Badge(
                    icon: state.isScanning
                        ? Icons.radar_rounded
                        : Icons.pause_circle_outline,
                    label: state.isScanning ? 'SCANNING' : 'PAUSED',
                    background: state.isScanning
                        ? scheme.primary
                        : scheme.surfaceContainerHigh,
                    foreground: state.isScanning
                        ? scheme.onPrimary
                        : scheme.onSurface,
                  ),
                ],
              ),
              SizedBox(height: previewWidget != null ? 110 : 16),
              if (previewWidget == null)
                Center(
                  child: Column(
                    children: [
                      Icon(
                        state.mode == BlindAssistanceMode.detectSurroundings
                            ? Icons.visibility_outlined
                            : Icons.document_scanner_outlined,
                        size: 48,
                        color: scheme.primary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        frame?.sceneLabel ??
                            (state.mode ==
                                    BlindAssistanceMode.detectSurroundings
                                ? 'Point camera forward to detect objects & people'
                                : 'Center text or signboard inside the frame'),
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              if (state.mode == BlindAssistanceMode.detectSurroundings)
                Row(
                  children: [
                    Expanded(
                      child: _ZoneMarker(
                        label: 'LEFT',
                        onVideo: previewWidget != null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ZoneMarker(
                        label: 'CENTER',
                        onVideo: previewWidget != null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ZoneMarker(
                        label: 'RIGHT',
                        onVideo: previewWidget != null,
                      ),
                    ),
                  ],
                )
              else
                Center(
                  child: Text(
                    'Frames are processed in memory and never saved.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: previewWidget != null
                          ? Colors.white
                          : scheme.onSurfaceVariant,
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
    required String title,
    required String subtitle,
    bool spinner = false,
    String? actionLabel,
    VoidCallback? onAction,
    Color? toneColor,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = toneColor ?? scheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (spinner)
            const CircularProgressIndicator()
          else
            Icon(icon, size: 44, color: fg),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh),
              label: Text(actionLabel),
              style: FilledButton.styleFrom(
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
        '${state.isDemoMode ? 'Simulated demo' : 'Live'} camera preview. '
            '${state.latestFrame?.sceneLabel ?? ''}',
    };
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: foreground),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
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
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: onVideo ? Colors.white70 : scheme.outlineVariant,
        ),
        color: onVideo
            ? Colors.black.withValues(alpha: 0.45)
            : scheme.surface.withValues(alpha: 0.7),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: onVideo ? Colors.white : scheme.onSurface,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
