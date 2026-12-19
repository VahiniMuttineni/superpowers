// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/sign_avatar_playback_state.dart';
import '../models/sign_token.dart';
import '../services/keyframed_sign_avatar_service.dart';
import '../services/sign_avatar_service.dart';

/// Embeddable contract widget owned exclusively by Member 3 for rendering the
/// virtual 3D ISL sign-language avatar or an accessible fallback card.
class SignAvatarViewContract extends StatefulWidget {
  const SignAvatarViewContract({
    super.key,
    required this.avatarService,
    this.reduceMotion = false,
    this.highContrast = false,
    this.sensoryFriendlyMode = false,
    this.textScale = 1.0,
    this.sourceText,
    this.rendererAvailable = true,
    this.fingerspellingActive = false,
    this.onUnsupportedToken,
    this.onRetry,
  });

  final SignAvatarService avatarService;
  final bool reduceMotion;
  final bool highContrast;
  final bool sensoryFriendlyMode;
  final double textScale;
  final String? sourceText;
  final bool rendererAvailable;
  final bool fingerspellingActive;
  final void Function(SignToken token)? onUnsupportedToken;
  final VoidCallback? onRetry;

  @override
  State<SignAvatarViewContract> createState() => _SignAvatarViewContractState();
}

class _SignAvatarViewContractState extends State<SignAvatarViewContract> {
  SignToken? _lastNotifiedUnsupported;

  void _maybeNotifyUnsupported(SignAvatarPlaybackState state) {
    final token = state.activeToken;
    if (state.status == SignAvatarPlaybackStatus.unsupportedFallback &&
        token != null &&
        token != _lastNotifiedUnsupported) {
      _lastNotifiedUnsupported = token;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onUnsupportedToken?.call(token);
        }
      });
    } else if (state.status == SignAvatarPlaybackStatus.idle ||
        state.status == SignAvatarPlaybackStatus.completed) {
      _lastNotifiedUnsupported = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final scale = widget.textScale.clamp(0.8, 2.0).toDouble();

    final surfaceColor = widget.highContrast
        ? colors.surface
        : widget.sensoryFriendlyMode
        ? colors.surfaceContainerLow
        : colors.surfaceContainerHighest;
    final borderColor = widget.highContrast
        ? colors.onSurface
        : colors.outlineVariant;
    final foregroundColor = colors.onSurface;
    final accentColor = widget.highContrast ? colors.onSurface : colors.primary;

    return ValueListenableBuilder<SignAvatarPlaybackState>(
      valueListenable: widget.avatarService.playbackState,
      builder: (context, state, _) {
        _maybeNotifyUnsupported(state);

        final isUnsupported =
            state.status == SignAvatarPlaybackStatus.unsupportedFallback ||
            (state.activeToken != null && !state.activeToken!.isSupported);
        final isRendererUnavailable =
            !widget.rendererAvailable ||
            state.status == SignAvatarPlaybackStatus.error;
        final service = widget.avatarService;
        final liveRendererView =
            !isRendererUnavailable && service is KeyframedSignAvatarService
            ? service.buildRendererView()
            : null;
        final activeGloss = state.activeToken?.gloss;
        final statusLabel =
            !widget.rendererAvailable &&
                state.status != SignAvatarPlaybackStatus.error
            ? 'Unavailable'
            : _statusLabel(state.status);

        return Semantics(
          container: true,
          label:
              'Virtual 3D ISL Sign Avatar viewport. Status: $statusLabel.'
              '${activeGloss != null ? ' Active sign: $activeGloss.' : ''}'
              '${widget.sourceText != null && widget.sourceText!.trim().isNotEmpty ? ' Source text: ${widget.sourceText}.' : ''}',
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor,
                width: widget.highContrast ? 2.5 : 1.2,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _StatusBadge(
                      label: statusLabel,
                      status:
                          !widget.rendererAvailable &&
                              state.status != SignAvatarPlaybackStatus.error
                          ? SignAvatarPlaybackStatus.error
                          : state.status,
                      highContrast: widget.highContrast,
                      textScale: scale,
                    ),
                    if (widget.reduceMotion)
                      Chip(
                        label: Text(
                          'Reduced Motion',
                          style: TextStyle(fontSize: 11 * scale),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    if (widget.fingerspellingActive)
                      Chip(
                        label: Text(
                          'Fingerspelling (A–Z Fallback)',
                          style: TextStyle(fontSize: 11 * scale),
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    Chip(
                      label: Text(
                        widget.rendererAvailable
                            ? 'ISL · Avatar'
                            : 'ISL · Fallback',
                        style: TextStyle(fontSize: 11 * scale),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _AvatarViewportStage(
                  state: state,
                  reduceMotion: widget.reduceMotion,
                  highContrast: widget.highContrast,
                  sensoryFriendlyMode: widget.sensoryFriendlyMode,
                  accentColor: accentColor,
                  foregroundColor: foregroundColor,
                  textScale: scale,
                  liveRendererView: liveRendererView,
                ),
                const SizedBox(height: 12),
                if (state.totalTokens > 0) ...[
                  LinearProgressIndicator(
                    value: state.progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                ],
                _ActiveGlossBar(
                  state: state,
                  textScale: scale,
                  highContrast: widget.highContrast,
                ),
                if (widget.sourceText != null &&
                    widget.sourceText!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Source text: ${widget.sourceText!}',
                    style: TextStyle(
                      fontSize: 13 * scale,
                      fontWeight: FontWeight.w500,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                if (isUnsupported && state.activeToken != null) ...[
                  const SizedBox(height: 10),
                  _UnsupportedSignFallbackCard(
                    token: state.activeToken!,
                    highContrast: widget.highContrast,
                    textScale: scale,
                  ),
                ],
                if (isRendererUnavailable) ...[
                  const SizedBox(height: 10),
                  _AvatarErrorBanner(
                    message:
                        state.errorMessage ??
                        '3D renderer unavailable — showing accessible text fallback${activeGloss != null ? ' for sign $activeGloss' : ''}.',
                    highContrast: widget.highContrast,
                    textScale: scale,
                    onRetry: widget.onRetry,
                  ),
                ],
                if (_hasPlaybackControls(state.status)) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (state.status == SignAvatarPlaybackStatus.playing ||
                          state.status ==
                              SignAvatarPlaybackStatus.unsupportedFallback)
                        OutlinedButton.icon(
                          onPressed: widget.avatarService.pause,
                          icon: const Icon(Icons.pause),
                          label: const Text('Pause'),
                        ),
                      if (state.status == SignAvatarPlaybackStatus.paused)
                        FilledButton.icon(
                          onPressed: widget.avatarService.resume,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Resume'),
                        ),
                      OutlinedButton.icon(
                        onPressed: widget.avatarService.stop,
                        icon: const Icon(Icons.stop),
                        label: const Text('Stop'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  bool _hasPlaybackControls(SignAvatarPlaybackStatus status) {
    return status == SignAvatarPlaybackStatus.playing ||
        status == SignAvatarPlaybackStatus.paused ||
        status == SignAvatarPlaybackStatus.unsupportedFallback;
  }

  String _statusLabel(SignAvatarPlaybackStatus status) {
    return switch (status) {
      SignAvatarPlaybackStatus.idle => 'Ready',
      SignAvatarPlaybackStatus.loading => 'Loading Avatar',
      SignAvatarPlaybackStatus.playing => 'Signing',
      SignAvatarPlaybackStatus.paused => 'Paused',
      SignAvatarPlaybackStatus.completed => 'Completed',
      SignAvatarPlaybackStatus.unsupportedFallback => 'Text Fallback',
      SignAvatarPlaybackStatus.error => 'Playback Error',
    };
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    required this.label,
    required this.status,
    required this.highContrast,
    required this.textScale,
  });

  final String label;
  final SignAvatarPlaybackStatus status;
  final bool highContrast;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (bg, fg, icon) = switch (status) {
      SignAvatarPlaybackStatus.playing => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
        Icons.accessibility_new,
      ),
      SignAvatarPlaybackStatus.unsupportedFallback => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
        Icons.text_fields,
      ),
      SignAvatarPlaybackStatus.error => (
        colors.errorContainer,
        colors.onErrorContainer,
        Icons.error_outline,
      ),
      SignAvatarPlaybackStatus.loading => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
        Icons.hourglass_top,
      ),
      SignAvatarPlaybackStatus.paused => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
        Icons.pause_circle_outline,
      ),
      SignAvatarPlaybackStatus.completed => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
        Icons.check_circle_outline,
      ),
      SignAvatarPlaybackStatus.idle => (
        colors.surfaceContainerHigh,
        colors.onSurface,
        Icons.person_outline,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highContrast ? colors.surface : bg,
        borderRadius: BorderRadius.circular(20),
        border: highContrast ? Border.all(color: colors.onSurface) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: highContrast ? colors.onSurface : fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: highContrast ? colors.onSurface : fg,
              fontWeight: FontWeight.w600,
              fontSize: 12 * textScale,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarViewportStage extends StatelessWidget {
  const _AvatarViewportStage({
    required this.state,
    required this.reduceMotion,
    required this.highContrast,
    required this.sensoryFriendlyMode,
    required this.accentColor,
    required this.foregroundColor,
    required this.textScale,
    this.liveRendererView,
  });

  final SignAvatarPlaybackState state;
  final bool reduceMotion;
  final bool highContrast;
  final bool sensoryFriendlyMode;
  final Color accentColor;
  final Color foregroundColor;
  final double textScale;
  final Widget? liveRendererView;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isSigning = state.status == SignAvatarPlaybackStatus.playing;
    final isLoading = state.status == SignAvatarPlaybackStatus.loading;
    final stageBg = highContrast
        ? colors.surface
        : sensoryFriendlyMode
        ? colors.surface
        : colors.surfaceContainerLow;

    if (liveRendererView != null) {
      return Container(
        height: 220,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: stageBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: highContrast ? foregroundColor : colors.outlineVariant,
            width: highContrast ? 2 : 1,
          ),
        ),
        child: liveRendererView,
      );
    }

    final figure = SizedBox(
      height: 170,
      width: double.infinity,
      child: CustomPaint(
        painter: _AvatarSilhouettePainter(
          primaryColor: accentColor,
          outlineColor: foregroundColor,
          isSigningPose: isSigning,
          poseSeed: state.activeIndex,
          highContrast: highContrast,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              isLoading
                  ? 'Loading 3D ISL Avatar...'
                  : state.activeToken != null
                  ? 'ISL Gloss: ${state.activeToken!.gloss}'
                  : '3D Human Sign Avatar Placeholder (ISL)',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13 * textScale,
                fontWeight: FontWeight.w600,
                color: foregroundColor,
              ),
            ),
          ),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: stageBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highContrast ? foregroundColor : colors.outlineVariant,
          width: highContrast ? 2 : 1,
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: reduceMotion
          ? figure
          : AnimatedScale(
              duration: const Duration(milliseconds: 220),
              scale: isSigning ? 1.02 : 1.0,
              child: figure,
            ),
    );
  }
}

class _AvatarSilhouettePainter extends CustomPainter {
  const _AvatarSilhouettePainter({
    required this.primaryColor,
    required this.outlineColor,
    required this.isSigningPose,
    required this.poseSeed,
    required this.highContrast,
  });

  final Color primaryColor;
  final Color outlineColor;
  final bool isSigningPose;
  final int poseSeed;
  final bool highContrast;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final bodyPaint = Paint()
      ..color = highContrast
          ? outlineColor.withAlpha(30)
          : primaryColor.withAlpha(42)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = highContrast ? outlineColor : primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = highContrast ? 3.0 : 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Head
    final headCenter = Offset(centerX, 34);
    canvas.drawCircle(headCenter, 18, bodyPaint);
    canvas.drawCircle(headCenter, 18, strokePaint);

    // Torso
    final torsoRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(centerX, 88), width: 64, height: 64),
      const Radius.circular(16),
    );
    canvas.drawRRect(torsoRect, bodyPaint);
    canvas.drawRRect(torsoRect, strokePaint);

    // Signing arm posture changes subtly per token index when signing.
    final lift = isSigningPose ? (poseSeed.isEven ? 24.0 : 14.0) : 0.0;
    final leftShoulder = Offset(centerX - 32, 66);
    final leftElbow = Offset(centerX - 54, 92 - lift * 0.4);
    final leftHand = Offset(centerX - 24, 88 - lift);

    final rightShoulder = Offset(centerX + 32, 66);
    final rightElbow = Offset(centerX + 54, 92 - lift * 0.5);
    final rightHand = Offset(centerX + 24, 84 - lift);

    final armsPath = Path()
      ..moveTo(leftShoulder.dx, leftShoulder.dy)
      ..lineTo(leftElbow.dx, leftElbow.dy)
      ..lineTo(leftHand.dx, leftHand.dy)
      ..moveTo(rightShoulder.dx, rightShoulder.dy)
      ..lineTo(rightElbow.dx, rightElbow.dy)
      ..lineTo(rightHand.dx, rightHand.dy);

    canvas.drawPath(armsPath, strokePaint);
    canvas.drawCircle(leftHand, 6, strokePaint);
    canvas.drawCircle(rightHand, 6, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _AvatarSilhouettePainter oldDelegate) {
    return oldDelegate.isSigningPose != isSigningPose ||
        oldDelegate.poseSeed != poseSeed ||
        oldDelegate.highContrast != highContrast ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.outlineColor != outlineColor;
  }
}

class _ActiveGlossBar extends StatelessWidget {
  const _ActiveGlossBar({
    required this.state,
    required this.textScale,
    required this.highContrast,
  });

  final SignAvatarPlaybackState state;
  final double textScale;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final token = state.activeToken;

    if (token == null) {
      return Text(
        'Enter English text below to preview an ISL sign sequence.',
        style: TextStyle(
          fontSize: 13 * textScale,
          color: colors.onSurfaceVariant,
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          child: Text(
            'Active Gloss: ${token.gloss}',
            style: TextStyle(
              fontSize: 15 * textScale,
              fontWeight: FontWeight.w700,
              color: colors.onSurface,
            ),
          ),
        ),
        if (state.totalTokens > 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: highContrast ? colors.onSurface : colors.outlineVariant,
              ),
            ),
            child: Text(
              '${state.activeIndex + 1} / ${state.totalTokens}',
              style: TextStyle(
                fontSize: 12 * textScale,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _UnsupportedSignFallbackCard extends StatelessWidget {
  const _UnsupportedSignFallbackCard({
    required this.token,
    required this.highContrast,
    required this.textScale,
  });

  final SignToken token;
  final bool highContrast;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: highContrast ? colors.surface : colors.tertiaryContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: highContrast ? colors.onSurface : colors.tertiary,
            width: highContrast ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              color: highContrast
                  ? colors.onSurface
                  : colors.onTertiaryContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Unsupported ISL sign "${token.gloss}": no bundled animation clip yet. Displaying text fallback without guessing.',
                style: TextStyle(
                  fontSize: 13 * textScale,
                  fontWeight: FontWeight.w600,
                  color: highContrast
                      ? colors.onSurface
                      : colors.onTertiaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarErrorBanner extends StatelessWidget {
  const _AvatarErrorBanner({
    required this.message,
    required this.highContrast,
    required this.textScale,
    this.onRetry,
  });

  final String message;
  final bool highContrast;
  final double textScale;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highContrast ? colors.surface : colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highContrast ? colors.onSurface : colors.error,
          width: highContrast ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            color: highContrast ? colors.onSurface : colors.onErrorContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13 * textScale,
                color: highContrast
                    ? colors.onSurface
                    : colors.onErrorContainer,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
