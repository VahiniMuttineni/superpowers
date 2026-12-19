// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/feature_view_status.dart';
import '../theme/sign_editorial_theme.dart';

/// Displays standard loading, error (with optional retry), unavailable, or
/// concise status guidance styled with Samanvaya's warm editorial palette.
class CommunicationStatusBanner extends StatelessWidget {
  const CommunicationStatusBanner({
    super.key,
    required this.stateInfo,
    this.highContrast = false,
    this.sensoryFriendlyMode = false,
    this.textScale = 1.0,
    this.onRetry,
  });

  final SignFeatureStateInfo stateInfo;
  final bool highContrast;
  final bool sensoryFriendlyMode;
  final double textScale;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final message = stateInfo.message?.trim();
    if (stateInfo.status == SignFeatureStatus.success &&
        (message == null || message.isEmpty)) {
      return const SizedBox.shrink();
    }

    final palette = SignEditorialPalette.maybeFromContext(
      context,
      highContrast: highContrast,
      sensoryFriendlyMode: sensoryFriendlyMode,
    );
    final safeScale = textScale.clamp(0.8, 2.0).toDouble();

    final (bg, border, fg, iconColor, icon) = switch (stateInfo.status) {
      SignFeatureStatus.loading => (
        palette.secondaryBackground,
        palette.border,
        palette.textPrimary,
        palette.textSecondary,
        Icons.hourglass_top_rounded,
      ),
      SignFeatureStatus.success => (
        palette.successSurface,
        palette.successBorder,
        palette.onSuccessSurface,
        palette.successAccent,
        Icons.check_circle_outline_rounded,
      ),
      SignFeatureStatus.error => (
        palette.errorSurface,
        palette.errorBorder,
        palette.onErrorSurface,
        palette.errorAccent,
        Icons.error_outline_rounded,
      ),
      SignFeatureStatus.unavailable => (
        palette.accentSurface,
        palette.accentBorder,
        palette.onAccentSurface,
        palette.accent,
        Icons.info_outline_rounded,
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
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: highContrast ? palette.cardBackground : bg,
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
          border: Border.all(
            color: highContrast ? palette.border : border,
            width: palette.borderWidth,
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
                  color: highContrast ? palette.textPrimary : fg,
                ),
              )
            else
              Icon(
                icon,
                size: 19,
                color: highContrast ? palette.textPrimary : iconColor,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                displayText,
                style: TextStyle(
                  fontSize: 13.5 * safeScale,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                  color: highContrast ? palette.textPrimary : fg,
                ),
              ),
            ),
            if (stateInfo.status == SignFeatureStatus.error &&
                stateInfo.canRetry &&
                onRetry != null) ...[
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(
                  backgroundColor: palette.cardBackground,
                  foregroundColor: palette.textPrimary,
                  minimumSize: const Size(76, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  shape: const StadiumBorder(),
                  side: BorderSide(
                    color: highContrast ? palette.border : border,
                    width: palette.borderWidth,
                  ),
                ),
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
