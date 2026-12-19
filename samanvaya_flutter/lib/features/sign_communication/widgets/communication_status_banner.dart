// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/feature_view_status.dart';

/// Displays standard loading, error (with optional retry), unavailable, or
/// concise status guidance following the Samanvaya 4-state feature convention.
class CommunicationStatusBanner extends StatelessWidget {
  const CommunicationStatusBanner({
    super.key,
    required this.stateInfo,
    this.highContrast = false,
    this.textScale = 1.0,
    this.onRetry,
  });

  final SignFeatureStateInfo stateInfo;
  final bool highContrast;
  final double textScale;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final message = stateInfo.message?.trim();
    if (stateInfo.status == SignFeatureStatus.success &&
        (message == null || message.isEmpty)) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;
    final (bg, fg, icon) = switch (stateInfo.status) {
      SignFeatureStatus.loading => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
        Icons.hourglass_top,
      ),
      SignFeatureStatus.success => (
        colors.surfaceContainerHigh,
        colors.onSurface,
        Icons.check_circle_outline,
      ),
      SignFeatureStatus.error => (
        colors.errorContainer,
        colors.onErrorContainer,
        Icons.error_outline,
      ),
      SignFeatureStatus.unavailable => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
        Icons.info_outline,
      ),
    };

    final displayText =
        message ??
        switch (stateInfo.status) {
          SignFeatureStatus.loading => 'Initializing...',
          SignFeatureStatus.success => 'Ready',
          SignFeatureStatus.error => 'An unexpected error occurred.',
          SignFeatureStatus.unavailable =>
            'This capability is unavailable on the current device.',
        };

    return Semantics(
      liveRegion: stateInfo.status != SignFeatureStatus.success,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: highContrast ? colors.surface : bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: highContrast ? colors.onSurface : colors.outlineVariant,
            width: highContrast ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            if (stateInfo.status == SignFeatureStatus.loading)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: highContrast ? colors.onSurface : fg,
                ),
              )
            else
              Icon(icon, size: 20, color: highContrast ? colors.onSurface : fg),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                displayText,
                style: TextStyle(
                  fontSize: 13 * textScale.clamp(0.8, 2.0),
                  fontWeight: FontWeight.w500,
                  color: highContrast ? colors.onSurface : fg,
                ),
              ),
            ),
            if (stateInfo.status == SignFeatureStatus.error &&
                stateInfo.canRetry &&
                onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
