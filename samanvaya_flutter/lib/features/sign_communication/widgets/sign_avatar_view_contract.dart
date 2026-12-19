// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/sign_avatar_playback_state.dart';
import '../models/sign_token.dart';
import '../services/keyframed_sign_avatar_service.dart';
import '../services/sign_avatar_service.dart';
import '../theme/sign_editorial_theme.dart';
import 'editorial_ui_primitives.dart';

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
    this.canReplay = false,
    this.onReplay,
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
  final bool canReplay;
  final VoidCallback? onReplay;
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
    final palette = SignEditorialPalette.maybeFromContext(
      context,
      highContrast: widget.highContrast,
      sensoryFriendlyMode: widget.sensoryFriendlyMode,
      reduceMotion: widget.reduceMotion,
    );
    final scale = widget.textScale.clamp(0.8, 2.0).toDouble();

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
        final activeGloss = state.activeToken?.gloss;
        final statusLabel =
            !widget.rendererAvailable &&
                state.status != SignAvatarPlaybackStatus.error
            ? 'Unavailable'
            : _statusLabel(state.status);
        final effectiveBadgeStatus =
            !widget.rendererAvailable &&
                state.status != SignAvatarPlaybackStatus.error
            ? SignAvatarPlaybackStatus.error
            : state.status;
        final canRunDemoPose =
            !isRendererUnavailable && service is KeyframedSignAvatarService;
        final isDemoPoseActive =
            state.activeToken?.gloss == 'TECHNICAL_TEST_POSE (Not ISL)';
        final showReplay =
            widget.onReplay != null &&
            (widget.canReplay ||
                (state.totalTokens > 0 && !isDemoPoseActive)) &&
            state.status != SignAvatarPlaybackStatus.loading;
        final showControls =
            _hasPlaybackControls(state.status) || showReplay || canRunDemoPose;

        return Semantics(
          container: true,
          label:
              'Virtual 3D ISL Sign Avatar viewport. Status: $statusLabel.'
              '${activeGloss != null ? ' Active sign: $activeGloss.' : ''}'
              '${widget.sourceText != null && widget.sourceText!.trim().isNotEmpty ? ' Source text: ${widget.sourceText}.' : ''}',
          child: EditorialCard(
            palette: palette,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'VIRTUAL 3D ISL ANIMATION STAGE',
                  style: SignEditorialTheme.eyebrowStyle(palette, scale),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _StatusBadge(
                      label: statusLabel,
                      status: effectiveBadgeStatus,
                      palette: palette,
                      textScale: scale,
                    ),
                    EditorialPillBadge(
                      label: isRendererUnavailable
                          ? 'ISL · Fallback'
                          : 'ISL · Avatar',
                      backgroundColor: palette.secondaryBackground,
                      foregroundColor: palette.textPrimary,
                      borderColor: palette.border,
                      borderWidth: palette.borderWidth,
                      textScale: scale,
                    ),
                    if (widget.reduceMotion)
                      EditorialPillBadge(
                        label: 'Reduced Motion',
                        backgroundColor: palette.background,
                        foregroundColor: palette.textPrimary,
                        borderColor: palette.border,
                        borderWidth: palette.borderWidth,
                        textScale: scale,
                      ),
                    if (widget.fingerspellingActive)
                      EditorialPillBadge(
                        label: 'Fingerspelling (A–Z Fallback)',
                        backgroundColor: palette.accentSurface,
                        foregroundColor: palette.onAccentSurface,
                        borderColor: palette.accentBorder,
                        borderWidth: palette.borderWidth,
                        textScale: scale,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (!isRendererUnavailable &&
                    service is KeyframedSignAvatarService)
                  ValueListenableBuilder<int>(
                    valueListenable: service.rendererViewRevision,
                    builder: (context, _, _) => _AvatarViewportStage(
                      state: state,
                      palette: palette,
                      reduceMotion: widget.reduceMotion,
                      textScale: scale,
                      liveRendererView: service.buildRendererView(),
                    ),
                  )
                else
                  _AvatarViewportStage(
                    state: state,
                    palette: palette,
                    reduceMotion: widget.reduceMotion,
                    textScale: scale,
                  ),
                const SizedBox(height: 14),
                if (state.totalTokens > 0) ...[
                  Semantics(
                    label:
                        'Animation progress ${(state.progress.clamp(0.0, 1.0) * 100).round()} percent',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            SignEditorialPalette.radiusPill,
                          ),
                          child: LinearProgressIndicator(
                            value: state.progress.clamp(0.0, 1.0),
                            minHeight: 7,
                            backgroundColor: palette.secondaryBackground,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              palette.highContrast
                                  ? palette.textPrimary
                                  : palette.accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ],
                _ActiveGlossBar(
                  state: state,
                  palette: palette,
                  textScale: scale,
                ),
                if (widget.sourceText != null &&
                    widget.sourceText!.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Source text: ${widget.sourceText!}',
                    style: TextStyle(
                      fontSize: 13 * scale,
                      fontWeight: FontWeight.w500,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
                if (isDemoPoseActive) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Renderer technical test pose only — not a verified ISL sign.',
                    style: TextStyle(
                      fontSize: 12.5 * scale,
                      fontWeight: FontWeight.w600,
                      color: palette.onAccentSurface,
                    ),
                  ),
                ],
                if (isUnsupported && state.activeToken != null) ...[
                  const SizedBox(height: 12),
                  _UnsupportedSignFallbackCard(
                    token: state.activeToken!,
                    palette: palette,
                    textScale: scale,
                  ),
                ],
                if (isRendererUnavailable) ...[
                  const SizedBox(height: 12),
                  _AvatarErrorBanner(
                    message:
                        state.errorMessage ??
                        '3D renderer unavailable — showing accessible text fallback${activeGloss != null ? ' for sign $activeGloss' : ''}.',
                    palette: palette,
                    textScale: scale,
                    onRetry: widget.onRetry,
                  ),
                ],
                if (showControls) ...[
                  const SizedBox(height: 14),
                  Divider(color: palette.border, height: 1, thickness: 1),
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
                          style: OutlinedButton.styleFrom(
                            backgroundColor: palette.cardBackground,
                            foregroundColor: palette.textPrimary,
                            shape: const StadiumBorder(),
                            side: BorderSide(
                              color: palette.border,
                              width: palette.borderWidth,
                            ),
                            minimumSize: Size(104, palette.minTouchTarget),
                          ),
                          icon: const Icon(Icons.pause_rounded, size: 18),
                          label: const Text('Pause'),
                        ),
                      if (state.status == SignAvatarPlaybackStatus.paused)
                        FilledButton.icon(
                          onPressed: widget.avatarService.resume,
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.buttonPrimary,
                            foregroundColor: palette.onButtonPrimary,
                            shape: const StadiumBorder(),
                            minimumSize: Size(112, palette.minTouchTarget),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: const Text('Resume'),
                        ),
                      if (showReplay)
                        if (state.status ==
                                SignAvatarPlaybackStatus.completed ||
                            state.status == SignAvatarPlaybackStatus.idle)
                          FilledButton.icon(
                            onPressed: widget.onReplay,
                            style: FilledButton.styleFrom(
                              backgroundColor: palette.buttonPrimary,
                              foregroundColor: palette.onButtonPrimary,
                              shape: const StadiumBorder(),
                              minimumSize: Size(112, palette.minTouchTarget),
                            ),
                            icon: const Icon(Icons.replay_rounded, size: 18),
                            label: const Text('Replay'),
                          )
                        else
                          OutlinedButton.icon(
                            onPressed: widget.onReplay,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: palette.cardBackground,
                              foregroundColor: palette.textPrimary,
                              shape: const StadiumBorder(),
                              side: BorderSide(
                                color: palette.border,
                                width: palette.borderWidth,
                              ),
                              minimumSize: Size(104, palette.minTouchTarget),
                            ),
                            icon: const Icon(Icons.replay_rounded, size: 18),
                            label: const Text('Replay'),
                          ),
                      if (_hasPlaybackControls(state.status))
                        OutlinedButton.icon(
                          onPressed: widget.avatarService.stop,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: palette.cardBackground,
                            foregroundColor: palette.textPrimary,
                            shape: const StadiumBorder(),
                            side: BorderSide(
                              color: palette.border,
                              width: palette.borderWidth,
                            ),
                            minimumSize: Size(100, palette.minTouchTarget),
                          ),
                          icon: const Icon(Icons.stop_rounded, size: 18),
                          label: const Text('Stop'),
                        ),
                      if (canRunDemoPose &&
                          state.status != SignAvatarPlaybackStatus.loading)
                        OutlinedButton.icon(
                          onPressed: service.playTechnicalTestPose,
                          style: OutlinedButton.styleFrom(
                            backgroundColor: palette.cardBackground,
                            foregroundColor: palette.textPrimary,
                            shape: const StadiumBorder(),
                            side: BorderSide(
                              color: palette.border,
                              width: palette.borderWidth,
                            ),
                            minimumSize: Size(132, palette.minTouchTarget),
                          ),
                          icon: const Icon(Icons.accessibility_new, size: 18),
                          label: const Text('Test Pose (Not ISL)'),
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
    required this.palette,
    required this.textScale,
  });

  final String label;
  final SignAvatarPlaybackStatus status;
  final SignEditorialPalette palette;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg, dot) = switch (status) {
      SignAvatarPlaybackStatus.playing => (
        palette.buttonPrimary,
        palette.buttonPrimary,
        palette.onButtonPrimary,
        palette.highContrast ? palette.onButtonPrimary : palette.accent,
      ),
      SignAvatarPlaybackStatus.completed => (
        palette.successSurface,
        palette.successBorder,
        palette.onSuccessSurface,
        palette.successAccent,
      ),
      SignAvatarPlaybackStatus.unsupportedFallback => (
        palette.accentSurface,
        palette.accentBorder,
        palette.onAccentSurface,
        palette.accent,
      ),
      SignAvatarPlaybackStatus.error => (
        palette.errorSurface,
        palette.errorBorder,
        palette.onErrorSurface,
        palette.errorAccent,
      ),
      SignAvatarPlaybackStatus.loading || SignAvatarPlaybackStatus.paused => (
        palette.secondaryBackground,
        palette.border,
        palette.textPrimary,
        palette.accent,
      ),
      SignAvatarPlaybackStatus.idle => (
        palette.successSurface,
        palette.successBorder,
        palette.onSuccessSurface,
        palette.successAccent,
      ),
    };

    return EditorialPillBadge(
      label: label,
      backgroundColor: palette.highContrast ? palette.cardBackground : bg,
      foregroundColor: palette.highContrast ? palette.textPrimary : fg,
      borderColor: palette.highContrast ? palette.border : border,
      borderWidth: palette.borderWidth,
      dotColor: palette.highContrast ? palette.textPrimary : dot,
      textScale: textScale,
    );
  }
}

class _AvatarViewportStage extends StatelessWidget {
  const _AvatarViewportStage({
    required this.state,
    required this.palette,
    required this.reduceMotion,
    required this.textScale,
    this.liveRendererView,
  });

  final SignAvatarPlaybackState state;
  final SignEditorialPalette palette;
  final bool reduceMotion;
  final double textScale;
  final Widget? liveRendererView;

  @override
  Widget build(BuildContext context) {
    final isSigning = state.status == SignAvatarPlaybackStatus.playing;
    final isLoading = state.status == SignAvatarPlaybackStatus.loading;
    final stageBg = palette.highContrast
        ? palette.cardBackground
        : palette.secondaryBackground;

    if (liveRendererView != null) {
      return Container(
        height: 280,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: stageBg,
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusStage),
          border: Border.all(
            color: palette.border,
            width: palette.borderWidth,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            liveRendererView!,
            if (isLoading)
              Container(
                color: palette.background.withAlpha(210),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: palette.buttonPrimary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Preparing 3D Humanoid Avatar...',
                      style: TextStyle(
                        fontSize: 13.5 * textScale,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    final figure = SizedBox(
      height: 212,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _AvatarSilhouettePainter(
                primaryColor: palette.highContrast
                    ? palette.textPrimary
                    : palette.buttonPrimary,
                accentColor: palette.highContrast
                    ? palette.textPrimary
                    : palette.accent,
                outlineColor: palette.textPrimary,
                isSigningPose: isSigning,
                poseSeed: state.activeIndex,
                highContrast: palette.highContrast,
              ),
            ),
          ),
          if (isLoading)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: palette.cardBackground.withAlpha(235),
                borderRadius: BorderRadius.circular(
                  SignEditorialPalette.radiusInput,
                ),
                border: Border.all(
                  color: palette.border,
                  width: palette.borderWidth,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: palette.buttonPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Loading 3D ISL Avatar...',
                      style: TextStyle(
                        fontSize: 12.5 * textScale,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: palette.cardBackground,
                borderRadius: BorderRadius.circular(
                  SignEditorialPalette.radiusPill,
                ),
                border: Border.all(
                  color: palette.border,
                  width: palette.borderWidth,
                ),
              ),
              child: Text(
                isLoading
                    ? 'Initializing Avatar...'
                    : state.activeToken != null
                    ? 'ISL Gloss: ${state.activeToken!.gloss}'
                    : '3D Human Sign Avatar Placeholder (ISL)',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12 * textScale,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: stageBg,
        borderRadius: BorderRadius.circular(SignEditorialPalette.radiusStage),
        border: Border.all(color: palette.border, width: palette.borderWidth),
      ),
      padding: const EdgeInsets.all(16),
      child: reduceMotion
          ? figure
          : AnimatedScale(
              duration: palette.animationDuration,
              scale: isSigning ? 1.02 : 1.0,
              child: figure,
            ),
    );
  }
}

class _AvatarSilhouettePainter extends CustomPainter {
  const _AvatarSilhouettePainter({
    required this.primaryColor,
    required this.accentColor,
    required this.outlineColor,
    required this.isSigningPose,
    required this.poseSeed,
    required this.highContrast,
  });

  final Color primaryColor;
  final Color accentColor;
  final Color outlineColor;
  final bool isSigningPose;
  final int poseSeed;
  final bool highContrast;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final bodyPaint = Paint()
      ..color = highContrast
          ? outlineColor.withAlpha(24)
          : accentColor.withAlpha(46)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = highContrast ? outlineColor : primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = highContrast ? 2.8 : 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Head
    final headCenter = Offset(centerX, 38);
    canvas.drawCircle(headCenter, 19, bodyPaint);
    canvas.drawCircle(headCenter, 19, strokePaint);

    // Torso
    final torsoRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(centerX, 94), width: 68, height: 68),
      const Radius.circular(18),
    );
    canvas.drawRRect(torsoRect, bodyPaint);
    canvas.drawRRect(torsoRect, strokePaint);

    // Signing arm posture shifts cleanly per active token index.
    final lift = isSigningPose ? (poseSeed.isEven ? 26.0 : 15.0) : 0.0;
    final leftShoulder = Offset(centerX - 34, 72);
    final leftElbow = Offset(centerX - 58, 100 - lift * 0.4);
    final leftHand = Offset(centerX - 28, 94 - lift);

    final rightShoulder = Offset(centerX + 34, 72);
    final rightElbow = Offset(centerX + 58, 100 - lift * 0.5);
    final rightHand = Offset(centerX + 28, 90 - lift);

    final armsPath = Path()
      ..moveTo(leftShoulder.dx, leftShoulder.dy)
      ..lineTo(leftElbow.dx, leftElbow.dy)
      ..lineTo(leftHand.dx, leftHand.dy)
      ..moveTo(rightShoulder.dx, rightShoulder.dy)
      ..lineTo(rightElbow.dx, rightElbow.dy)
      ..lineTo(rightHand.dx, rightHand.dy);

    canvas.drawPath(armsPath, strokePaint);
    canvas.drawCircle(leftHand, 6, bodyPaint);
    canvas.drawCircle(leftHand, 6, strokePaint);
    canvas.drawCircle(rightHand, 6, bodyPaint);
    canvas.drawCircle(rightHand, 6, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _AvatarSilhouettePainter oldDelegate) {
    return oldDelegate.isSigningPose != isSigningPose ||
        oldDelegate.poseSeed != poseSeed ||
        oldDelegate.highContrast != highContrast ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.outlineColor != outlineColor;
  }
}

class _ActiveGlossBar extends StatelessWidget {
  const _ActiveGlossBar({
    required this.state,
    required this.palette,
    required this.textScale,
  });

  final SignAvatarPlaybackState state;
  final SignEditorialPalette palette;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final token = state.activeToken;

    if (token == null) {
      return Text(
        'Enter an English sentence and tap Translate to Sign to animate the 3D ISL avatar.',
        style: SignEditorialTheme.bodyMutedStyle(palette, textScale, size: 13),
      );
    }

    final pct = (state.progress.clamp(0.0, 1.0) * 100).round();

    return Row(
      children: [
        Expanded(
          child: Text(
            'Active Gloss: ${token.gloss}',
            style: TextStyle(
              fontSize: 15.5 * textScale,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: palette.textPrimary,
            ),
          ),
        ),
        if (state.totalTokens > 0) ...[
          const SizedBox(width: 8),
          EditorialPillBadge(
            label: '${state.activeIndex + 1} / ${state.totalTokens} · $pct%',
            backgroundColor: palette.secondaryBackground,
            foregroundColor: palette.textPrimary,
            borderColor: palette.border,
            borderWidth: palette.borderWidth,
            textScale: textScale,
          ),
        ],
      ],
    );
  }
}

class _UnsupportedSignFallbackCard extends StatelessWidget {
  const _UnsupportedSignFallbackCard({
    required this.token,
    required this.palette,
    required this.textScale,
  });

  final SignToken token;
  final SignEditorialPalette palette;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: palette.highContrast
              ? palette.cardBackground
              : palette.accentSurface,
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
          border: Border.all(
            color: palette.highContrast ? palette.border : palette.accentBorder,
            width: palette.borderWidth,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              size: 19,
              color: palette.highContrast
                  ? palette.textPrimary
                  : palette.accent,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Unsupported ISL sign "${token.gloss}": no bundled animation clip yet. Displaying text fallback without guessing.',
                style: TextStyle(
                  fontSize: 13 * textScale,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                  color: palette.highContrast
                      ? palette.textPrimary
                      : palette.onAccentSurface,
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
    required this.palette,
    required this.textScale,
    this.onRetry,
  });

  final String message;
  final SignEditorialPalette palette;
  final double textScale;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.highContrast
            ? palette.cardBackground
            : palette.errorSurface,
        borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
        border: Border.all(
          color: palette.highContrast ? palette.border : palette.errorBorder,
          width: palette.borderWidth,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 19,
            color: palette.highContrast
                ? palette.textPrimary
                : palette.errorAccent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13 * textScale,
                height: 1.35,
                color: palette.highContrast
                    ? palette.textPrimary
                    : palette.onErrorSurface,
              ),
            ),
          ),
          if (onRetry != null) ...[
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
                  color: palette.highContrast
                      ? palette.border
                      : palette.errorBorder,
                  width: palette.borderWidth,
                ),
              ),
              child: const Text('Retry'),
            ),
          ],
        ],
      ),
    );
  }
}
