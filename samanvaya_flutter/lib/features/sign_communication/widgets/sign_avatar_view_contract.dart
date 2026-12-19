// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/isl_gesture_definition.dart';
import '../models/sign_avatar_playback_state.dart';
import '../models/sign_token.dart';
import '../services/isl_gesture_library.dart';
import '../services/keyframed_sign_avatar_service.dart';
import '../services/pending_review_drafts.dart';
import '../services/sign_avatar_service.dart';
import '../theme/sign_editorial_theme.dart';
import 'editorial_ui_primitives.dart';

/// Embeddable contract widget owned exclusively by Member 3 for rendering the
/// virtual 3D ISL sign-language avatar, full studio playback controls, or an
/// accessible fallback card.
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
    this.onPlay,
    this.onUnsupportedToken,
    this.onRetry,
    this.stageHeight,
    this.showFullControlBar = false,
    this.playbackSpeed = 1.0,
    this.onSpeedChanged,
    this.interSignPauseMs,
    this.onInterSignPauseChanged,
    this.cameraViewMode = 'upperBody',
    this.onCameraViewChanged,
    this.activeTokenStatus,
    this.queueTokens = const [],
    this.skippedPunctuation = const [],
    this.pendingReviewDrafts = const [],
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
  final VoidCallback? onPlay;
  final void Function(SignToken token)? onUnsupportedToken;
  final VoidCallback? onRetry;
  final double? stageHeight;
  final bool showFullControlBar;
  final double playbackSpeed;
  final ValueChanged<double>? onSpeedChanged;
  final int? interSignPauseMs;
  final ValueChanged<int>? onInterSignPauseChanged;
  final String cameraViewMode;
  final ValueChanged<String>? onCameraViewChanged;
  final IslGestureValidationStatus? activeTokenStatus;
  final List<SignToken> queueTokens;
  final List<String> skippedPunctuation;
  final List<PendingReviewDraft> pendingReviewDrafts;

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

  IslGestureValidationStatus? _resolveActiveProvenance(
    SignAvatarPlaybackState state,
  ) {
    if (widget.activeTokenStatus != null) {
      return widget.activeTokenStatus;
    }
    final token = state.activeToken;
    if (token == null) {
      return null;
    }
    if (token.gloss == IslGestureLibrary.technicalTestPoseGloss) {
      return IslGestureValidationStatus.demoTestOnly;
    }
    if (!token.isSupported) {
      if (widget.pendingReviewDrafts.any(
        (d) => d.gloss.toUpperCase() == token.gloss.trim().toUpperCase(),
      )) {
        return IslGestureValidationStatus.pendingReviewDraft;
      }
      return widget.fingerspellingActive
          ? IslGestureValidationStatus.fingerspellingFallback
          : IslGestureValidationStatus.unsupported;
    }
    return IslGestureValidationStatus.verifiedIsl;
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

        final activeGloss = state.activeToken?.gloss;
        final activeDraft = activeGloss == null
            ? null
            : widget.pendingReviewDrafts.cast<PendingReviewDraft?>().firstWhere(
                (d) =>
                    d!.gloss.toUpperCase() == activeGloss.trim().toUpperCase(),
                orElse: () => null,
              );
        final isPendingDraftActive = activeDraft != null;
        final isUnsupported =
            !isPendingDraftActive &&
            (state.status == SignAvatarPlaybackStatus.unsupportedFallback ||
                (state.activeToken != null && !state.activeToken!.isSupported));
        final isRendererUnavailable =
            !widget.rendererAvailable ||
            state.status == SignAvatarPlaybackStatus.error;
        final service = widget.avatarService;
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
            state.activeToken?.gloss ==
            IslGestureLibrary.technicalTestPoseGloss;
        final provenance = _resolveActiveProvenance(state);
        final showReplay =
            widget.onReplay != null &&
            (widget.canReplay ||
                (state.totalTokens > 0 && !isDemoPoseActive)) &&
            state.status != SignAvatarPlaybackStatus.loading;
        final showCompactControls =
            !widget.showFullControlBar &&
            (_hasPlaybackControls(state.status) ||
                showReplay ||
                canRunDemoPose);
        final resolvedStageHeight = widget.stageHeight ?? 280.0;

        return Semantics(
          container: true,
          label:
              'Virtual 3D ISL Sign Avatar viewport. Status: $statusLabel.'
              '${activeGloss != null ? (isUnsupported ? ' Unsupported ISL gesture: $activeGloss.' : ' Active sign: $activeGloss.') : ''}'
              '${widget.sourceText != null && widget.sourceText!.trim().isNotEmpty ? ' Source text: ${widget.sourceText}.' : ''}',
          child: EditorialCard(
            palette: palette,
            padding: EdgeInsets.all(widget.showFullControlBar ? 20 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.showFullControlBar
                              ? 'SECTION 02 · 3D SIGNING STAGE'
                              : 'VIRTUAL 3D ISL ANIMATION STAGE',
                          style: SignEditorialTheme.eyebrowStyle(
                            palette,
                            scale,
                          ),
                        ),
                        const SizedBox(height: 6),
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
                            if (provenance != null)
                              _ProvenanceBadge(
                                status: provenance,
                                palette: palette,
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
                      ],
                    ),
                    if (!isRendererUnavailable &&
                        service is KeyframedSignAvatarService &&
                        widget.onCameraViewChanged != null)
                      _CameraPresetSelector(
                        selectedMode: widget.cameraViewMode,
                        palette: palette,
                        textScale: scale,
                        onSelected: widget.onCameraViewChanged!,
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
                      height: resolvedStageHeight,
                      liveRendererView: service.buildRendererView(),
                    ),
                  )
                else
                  _AvatarViewportStage(
                    state: state,
                    palette: palette,
                    reduceMotion: widget.reduceMotion,
                    textScale: scale,
                    height: resolvedStageHeight,
                  ),
                const SizedBox(height: 14),
                if (state.totalTokens > 0 || widget.showFullControlBar) ...[
                  Semantics(
                    label:
                        'Animation progress ${(state.progress.clamp(0.0, 1.0) * 100).round()} percent',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        SignEditorialPalette.radiusPill,
                      ),
                      child: LinearProgressIndicator(
                        value: state.totalTokens > 0
                            ? state.progress.clamp(0.0, 1.0)
                            : 0.0,
                        minHeight: 7,
                        backgroundColor: palette.secondaryBackground,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          palette.highContrast
                              ? palette.textPrimary
                              : palette.accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (widget.showFullControlBar)
                  _StudioPlaybackControlBar(
                    state: state,
                    statusLabel: statusLabel,
                    provenance: provenance,
                    palette: palette,
                    textScale: scale,
                    playbackSpeed: widget.playbackSpeed,
                    canReplay: widget.canReplay,
                    canPlay:
                        state.status != SignAvatarPlaybackStatus.loading &&
                        (widget.onPlay != null &&
                            (widget.canReplay ||
                                state.status ==
                                    SignAvatarPlaybackStatus.paused)),
                    canRunDemoPose: canRunDemoPose,
                    onPlay: widget.onPlay,
                    onPause: widget.avatarService.pause,
                    onResume: widget.avatarService.resume,
                    onStop: widget.avatarService.stop,
                    onReplay: widget.onReplay,
                    onSpeedChanged: widget.onSpeedChanged,
                    keyframedService: service is KeyframedSignAvatarService
                        ? service
                        : null,
                    interSignPauseMs: widget.interSignPauseMs,
                    onInterSignPauseChanged: widget.onInterSignPauseChanged,
                    queueTokens: widget.queueTokens,
                    skippedPunctuation: widget.skippedPunctuation,
                    pendingReviewDrafts: widget.pendingReviewDrafts,
                    onRunDemoPose: service is KeyframedSignAvatarService
                        ? service.playTechnicalTestPose
                        : null,
                  )
                else
                  _ActiveGlossBar(
                    state: state,
                    palette: palette,
                    textScale: scale,
                  ),
                if (widget.sourceText != null &&
                    widget.sourceText!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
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
                if (activeDraft != null) ...[
                  const SizedBox(height: 12),
                  _PendingReviewAttributionCard(
                    draft: activeDraft,
                    palette: palette,
                    textScale: scale,
                  ),
                ] else if (isUnsupported && state.activeToken != null) ...[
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
                if (showCompactControls) ...[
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

class _CameraPresetSelector extends StatelessWidget {
  const _CameraPresetSelector({
    required this.selectedMode,
    required this.palette,
    required this.textScale,
    required this.onSelected,
  });

  final String selectedMode;
  final SignEditorialPalette palette;
  final double textScale;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    const presets = <(String, String)>[
      ('upperBody', 'Upper Body'),
      ('fullBody', 'Full Body'),
      ('handsCloseup', 'Hands'),
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (mode, label) in presets)
          Semantics(
            button: true,
            selected: selectedMode == mode,
            label: 'Camera view: $label',
            child: ChoiceChip(
              label: Text(
                label,
                style: TextStyle(
                  fontSize: 12 * textScale,
                  fontWeight: FontWeight.w600,
                ),
              ),
              selected: selectedMode == mode,
              onSelected: (_) => onSelected(mode),
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              side: BorderSide(
                color: selectedMode == mode
                    ? palette.buttonPrimary
                    : palette.border,
                width: palette.borderWidth,
              ),
              backgroundColor: palette.cardBackground,
              selectedColor: palette.secondaryBackground,
              labelStyle: TextStyle(color: palette.textPrimary),
            ),
          ),
      ],
    );
  }
}

class _StudioPlaybackControlBar extends StatelessWidget {
  const _StudioPlaybackControlBar({
    required this.state,
    required this.statusLabel,
    required this.provenance,
    required this.palette,
    required this.textScale,
    required this.playbackSpeed,
    required this.canReplay,
    required this.canPlay,
    required this.canRunDemoPose,
    this.onPlay,
    this.onPause,
    this.onResume,
    this.onStop,
    this.onReplay,
    this.onSpeedChanged,
    this.keyframedService,
    this.interSignPauseMs,
    this.onInterSignPauseChanged,
    this.queueTokens = const [],
    this.skippedPunctuation = const [],
    this.pendingReviewDrafts = const [],
    this.onRunDemoPose,
  });

  final SignAvatarPlaybackState state;
  final String statusLabel;
  final IslGestureValidationStatus? provenance;
  final SignEditorialPalette palette;
  final double textScale;
  final double playbackSpeed;
  final bool canReplay;
  final bool canPlay;
  final bool canRunDemoPose;
  final VoidCallback? onPlay;
  final VoidCallback? onPause;
  final VoidCallback? onResume;
  final VoidCallback? onStop;
  final VoidCallback? onReplay;
  final ValueChanged<double>? onSpeedChanged;
  final KeyframedSignAvatarService? keyframedService;
  final int? interSignPauseMs;
  final ValueChanged<int>? onInterSignPauseChanged;
  final List<SignToken> queueTokens;
  final List<String> skippedPunctuation;
  final List<PendingReviewDraft> pendingReviewDrafts;
  final VoidCallback? onRunDemoPose;

  @override
  Widget build(BuildContext context) {
    final token = state.activeToken;
    final currentPos = state.totalTokens > 0 ? state.activeIndex + 1 : 0;
    final total = state.totalTokens;
    final pct = state.totalTokens > 0
        ? (state.progress.clamp(0.0, 1.0) * 100).round()
        : 0;
    final activeDraft = token == null
        ? null
        : pendingReviewDrafts.cast<PendingReviewDraft?>().firstWhere(
            (d) => d!.gloss.toUpperCase() == token.gloss.trim().toUpperCase(),
            orElse: () => null,
          );
    final isPendingDraftActive = activeDraft != null;
    final isTokenUnsupported =
        !isPendingDraftActive &&
        (state.status == SignAvatarPlaybackStatus.unsupportedFallback ||
            (token != null && !token.isSupported));
    final isOnlyFallback =
        state.status == SignAvatarPlaybackStatus.unsupportedFallback &&
        state.progress == 0.0 &&
        total > 0;
    final isSettledFallback =
        state.status == SignAvatarPlaybackStatus.unsupportedFallback &&
        state.isUnavailable;
    final isActivePlayback =
        state.status == SignAvatarPlaybackStatus.playing ||
        (state.status == SignAvatarPlaybackStatus.unsupportedFallback &&
            !isSettledFallback);
    final isPaused = state.status == SignAvatarPlaybackStatus.paused;
    final canStop = isActivePlayback || isPaused;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
        border: Border.all(color: palette.border, width: palette.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isPendingDraftActive
                        ? PendingReviewDrafts.pendingBannerLabel.toUpperCase()
                        : isTokenUnsupported
                        ? 'UNSUPPORTED ISL GESTURE'
                        : 'CURRENT SIGN',
                    style: SignEditorialTheme.eyebrowStyle(palette, textScale),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    token == null
                        ? 'No sign playing yet'
                        : isPendingDraftActive
                        ? 'Draft Preview: ${token.gloss} (Not Validated)'
                        : isTokenUnsupported
                        ? 'No animation available for "${token.gloss}"'
                        : 'Active Gloss: ${token.gloss}',
                    style: TextStyle(
                      fontSize: 15.5 * textScale,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      color: palette.textPrimary,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  EditorialPillBadge(
                    label: isOnlyFallback
                        ? '0 animated / $total requested'
                        : total > 0
                        ? '$currentPos / $total · $pct%'
                        : '0 / 0 signs',
                    backgroundColor: palette.cardBackground,
                    foregroundColor: palette.textPrimary,
                    borderColor: palette.border,
                    borderWidth: palette.borderWidth,
                    textScale: textScale,
                  ),
                  EditorialPillBadge(
                    label: 'State: $statusLabel',
                    backgroundColor: palette.secondaryBackground,
                    foregroundColor: palette.textPrimary,
                    borderColor: palette.border,
                    borderWidth: palette.borderWidth,
                    textScale: textScale,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (queueTokens.isNotEmpty ||
              (state.activeToken != null &&
                  state.activeToken!.gloss ==
                      IslGestureLibrary.technicalTestPoseGloss)) ...[
            _LiveProcessedTextTicker(
              tokens: queueTokens.isNotEmpty
                  ? queueTokens
                  : [state.activeToken!],
              state: state,
              skippedPunctuation: skippedPunctuation,
              pendingReviewDrafts: pendingReviewDrafts,
              palette: palette,
              textScale: textScale,
            ),
            const SizedBox(height: 12),
          ] else if (skippedPunctuation.isNotEmpty) ...[
            Text(
              'Punctuation skipped: ${skippedPunctuation.join(' ')}',
              style: TextStyle(
                fontSize: 12 * textScale,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Divider(color: palette.border, height: 1, thickness: 1),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                button: true,
                label: 'Play sign sequence',
                child: FilledButton.icon(
                  onPressed: canPlay && !isActivePlayback ? onPlay : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.buttonPrimary,
                    foregroundColor: palette.onButtonPrimary,
                    shape: const StadiumBorder(),
                    minimumSize: Size(92, palette.minTouchTarget),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 19),
                  label: const Text('Play'),
                ),
              ),
              Semantics(
                button: true,
                label: 'Pause sign playback',
                child: OutlinedButton.icon(
                  onPressed: isActivePlayback ? onPause : null,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: palette.cardBackground,
                    foregroundColor: palette.textPrimary,
                    shape: const StadiumBorder(),
                    side: BorderSide(
                      color: palette.border,
                      width: palette.borderWidth,
                    ),
                    minimumSize: Size(96, palette.minTouchTarget),
                  ),
                  icon: const Icon(Icons.pause_rounded, size: 18),
                  label: const Text('Pause'),
                ),
              ),
              Semantics(
                button: true,
                label: 'Resume sign playback',
                child: OutlinedButton.icon(
                  onPressed: isPaused ? onResume : null,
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
                  icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                  label: const Text('Resume'),
                ),
              ),
              Semantics(
                button: true,
                label: 'Stop sign playback',
                child: OutlinedButton.icon(
                  onPressed: canStop ? onStop : null,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: palette.cardBackground,
                    foregroundColor: palette.textPrimary,
                    shape: const StadiumBorder(),
                    side: BorderSide(
                      color: palette.border,
                      width: palette.borderWidth,
                    ),
                    minimumSize: Size(92, palette.minTouchTarget),
                  ),
                  icon: const Icon(Icons.stop_rounded, size: 18),
                  label: const Text('Stop'),
                ),
              ),
              Semantics(
                button: true,
                label: 'Replay last sign sequence',
                child: OutlinedButton.icon(
                  onPressed:
                      canReplay &&
                          state.status != SignAvatarPlaybackStatus.loading
                      ? onReplay
                      : null,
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
                  icon: const Icon(Icons.replay_rounded, size: 18),
                  label: const Text('Replay'),
                ),
              ),
              if (canRunDemoPose &&
                  onRunDemoPose != null &&
                  state.status != SignAvatarPlaybackStatus.loading)
                Semantics(
                  button: true,
                  label:
                      'Play technical renderer test pose (demonstration only, not ISL)',
                  child: OutlinedButton.icon(
                    onPressed: onRunDemoPose,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: palette.secondaryBackground,
                      foregroundColor: palette.textPrimary,
                      shape: const StadiumBorder(),
                      side: BorderSide(
                        color: palette.highContrast
                            ? palette.border
                            : palette.accentBorder,
                        width: palette.borderWidth,
                      ),
                      minimumSize: Size(154, palette.minTouchTarget),
                    ),
                    icon: const Icon(Icons.accessibility_new, size: 18),
                    label: const Text('Test Pose (Not ISL)'),
                  ),
                ),
            ],
          ),
          if (onSpeedChanged != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.speed_rounded,
                  size: 18,
                  color: palette.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Speed',
                  style: TextStyle(
                    fontSize: 13 * textScale,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                Expanded(
                  child: Semantics(
                    slider: true,
                    label:
                        'Animation speed ${playbackSpeed.toStringAsFixed(2)} times normal speed',
                    child: Slider(
                      value: playbackSpeed.clamp(0.5, 2.0),
                      min: 0.5,
                      max: 2.0,
                      divisions: 6,
                      label: '${playbackSpeed.toStringAsFixed(2)}×',
                      activeColor: palette.highContrast
                          ? palette.textPrimary
                          : palette.accent,
                      inactiveColor: palette.secondaryBackground,
                      onChanged: onSpeedChanged,
                    ),
                  ),
                ),
                SizedBox(
                  width: 50,
                  child: Text(
                    '${playbackSpeed.toStringAsFixed(2)}×',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 13 * textScale,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                      fontFeatures: SignEditorialTheme.tabularFigures,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (onInterSignPauseChanged != null || keyframedService != null) ...[
            const SizedBox(height: 6),
            _PauseBetweenSignsSlider(
              palette: palette,
              textScale: textScale,
              initialPauseMs:
                  interSignPauseMs ?? keyframedService?.interSignPauseMs ?? 150,
              controlledPauseMs: interSignPauseMs,
              onChanged: (ms) {
                if (onInterSignPauseChanged != null) {
                  onInterSignPauseChanged!(ms);
                } else {
                  keyframedService?.setInterSignPauseMs(ms);
                }
              },
            ),
          ],
          if (provenance != null) ...[
            const SizedBox(height: 4),
            Text(
              'Classification: ${provenance!.label}',
              style: TextStyle(
                fontSize: 12 * textScale,
                color: palette.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LiveProcessedTextTicker extends StatelessWidget {
  const _LiveProcessedTextTicker({
    required this.tokens,
    required this.state,
    required this.skippedPunctuation,
    this.pendingReviewDrafts = const [],
    required this.palette,
    required this.textScale,
  });

  final List<SignToken> tokens;
  final SignAvatarPlaybackState state;
  final List<String> skippedPunctuation;
  final List<PendingReviewDraft> pendingReviewDrafts;
  final SignEditorialPalette palette;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final isDemo =
        tokens.length == 1 &&
        tokens.single.gloss == IslGestureLibrary.technicalTestPoseGloss;
    final activeIdx = state.totalTokens > 0
        ? state.activeIndex.clamp(0, tokens.length - 1)
        : -1;
    final isDone = state.status == SignAvatarPlaybackStatus.completed;
    final isSettledFallback =
        state.status == SignAvatarPlaybackStatus.unsupportedFallback &&
        state.progress == 0.0;
    final processedCount = isDone
        ? tokens.length
        : isSettledFallback
        ? 0
        : (activeIdx >= 0 ? activeIdx + 1 : 0);

    return Semantics(
      container: true,
      liveRegion: true,
      label: isSettledFallback
          ? 'Processed text queue: 0 animated out of ${tokens.length} requested.'
          : 'Processed text queue: $processedCount of ${tokens.length}.',
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: palette.cardBackground,
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
          border: Border.all(color: palette.border, width: palette.borderWidth),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'PROCESSED TEXT QUEUE',
                  style: SignEditorialTheme.eyebrowStyle(palette, textScale),
                ),
                Text(
                  isSettledFallback
                      ? 'Queue: 0 / ${tokens.length} animated'
                      : 'Queue: $processedCount / ${tokens.length} processed',
                  style: TextStyle(
                    fontSize: 11.5 * textScale,
                    fontWeight: FontWeight.w600,
                    color: palette.textSecondary,
                    fontFeatures: SignEditorialTheme.tabularFigures,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < tokens.length; i++)
                  _buildTokenChip(
                    index: i,
                    token: tokens[i],
                    isActive: !isDone && i == activeIdx,
                    isCompleted:
                        isDone || (i < activeIdx && !isSettledFallback),
                    isDemo: isDemo,
                  ),
              ],
            ),
            if (skippedPunctuation.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Punctuation skipped safely: ${skippedPunctuation.join(' ')}',
                style: TextStyle(
                  fontSize: 11.5 * textScale,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTokenChip({
    required int index,
    required SignToken token,
    required bool isActive,
    required bool isCompleted,
    required bool isDemo,
  }) {
    final isDraft = pendingReviewDrafts.any(
      (d) => d.gloss.toUpperCase() == token.gloss.trim().toUpperCase(),
    );
    final isUnsupported = !token.isSupported && !isDraft;
    final (Color bg, Color fg, Color border) = isActive
        ? (isUnsupported || isDraft
              ? (
                  palette.accentSurface,
                  palette.onAccentSurface,
                  palette.accentBorder,
                )
              : (
                  palette.buttonPrimary,
                  palette.onButtonPrimary,
                  palette.buttonPrimary,
                ))
        : isCompleted
        ? (isUnsupported || isDraft
              ? (
                  palette.accentSurface,
                  palette.onAccentSurface,
                  palette.accentBorder,
                )
              : (
                  palette.successSurface,
                  palette.onSuccessSurface,
                  palette.successBorder,
                ))
        : (palette.background, palette.textPrimary, palette.border);

    final prefix = isDraft
        ? 'Draft (Not Validated): '
        : isUnsupported
        ? 'Fallback: '
        : isDemo
        ? 'Demo: '
        : '${index + 1}. ';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: palette.highContrast ? palette.cardBackground : bg,
        borderRadius: BorderRadius.circular(SignEditorialPalette.radiusPill),
        border: Border.all(
          color: palette.highContrast && isActive
              ? palette.textPrimary
              : border,
          width: isActive ? 1.8 : palette.borderWidth,
        ),
      ),
      child: Text(
        '$prefix${token.gloss}',
        style: TextStyle(
          fontSize: 12 * textScale,
          fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
          color: palette.highContrast ? palette.textPrimary : fg,
        ),
      ),
    );
  }
}

class _PauseBetweenSignsSlider extends StatefulWidget {
  const _PauseBetweenSignsSlider({
    required this.palette,
    required this.textScale,
    required this.initialPauseMs,
    required this.controlledPauseMs,
    required this.onChanged,
  });

  final SignEditorialPalette palette;
  final double textScale;
  final int initialPauseMs;
  final int? controlledPauseMs;
  final ValueChanged<int> onChanged;

  @override
  State<_PauseBetweenSignsSlider> createState() =>
      _PauseBetweenSignsSliderState();
}

class _PauseBetweenSignsSliderState extends State<_PauseBetweenSignsSlider> {
  late int _localPauseMs;

  @override
  void initState() {
    super.initState();
    _localPauseMs = widget.initialPauseMs.clamp(0, 1500);
  }

  @override
  void didUpdateWidget(covariant _PauseBetweenSignsSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controlledPauseMs != null) {
      _localPauseMs = widget.controlledPauseMs!.clamp(0, 1500);
    } else if (oldWidget.initialPauseMs != widget.initialPauseMs) {
      _localPauseMs = widget.initialPauseMs.clamp(0, 1500);
    }
  }

  @override
  Widget build(BuildContext context) {
    final valueMs = (widget.controlledPauseMs ?? _localPauseMs).clamp(0, 1500);
    final slider = Semantics(
      slider: true,
      label: 'Pause between signs $valueMs milliseconds',
      child: Slider(
        value: valueMs.toDouble(),
        min: 0,
        max: 1500,
        divisions: 15,
        label: '$valueMs ms',
        activeColor: widget.palette.highContrast
            ? widget.palette.textPrimary
            : widget.palette.accent,
        inactiveColor: widget.palette.secondaryBackground,
        onChanged: (raw) {
          final snapped = (raw / 100).round() * 100;
          final clamped = snapped.clamp(0, 1500);
          setState(() {
            _localPauseMs = clamped;
          });
          widget.onChanged(clamped);
        },
      ),
    );
    final valueText = SizedBox(
      width: 64,
      child: Text(
        '$valueMs ms',
        textAlign: TextAlign.right,
        style: TextStyle(
          fontSize: 13 * widget.textScale,
          fontWeight: FontWeight.w700,
          color: widget.palette.textPrimary,
          fontFeatures: SignEditorialTheme.tabularFigures,
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 460 || widget.textScale > 1.25;
        if (isCompact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.pause_circle_outline_rounded,
                    size: 18,
                    color: widget.palette.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pause Between Signs',
                      style: TextStyle(
                        fontSize: 13 * widget.textScale,
                        fontWeight: FontWeight.w600,
                        color: widget.palette.textPrimary,
                      ),
                    ),
                  ),
                  valueText,
                ],
              ),
              slider,
            ],
          );
        }
        return Row(
          children: [
            Icon(
              Icons.pause_circle_outline_rounded,
              size: 18,
              color: widget.palette.textSecondary,
            ),
            const SizedBox(width: 8),
            Text(
              'Pause Between Signs',
              style: TextStyle(
                fontSize: 13 * widget.textScale,
                fontWeight: FontWeight.w600,
                color: widget.palette.textPrimary,
              ),
            ),
            Expanded(child: slider),
            valueText,
          ],
        );
      },
    );
  }
}

class _ProvenanceBadge extends StatelessWidget {
  const _ProvenanceBadge({
    required this.status,
    required this.palette,
    required this.textScale,
  });

  final IslGestureValidationStatus status;
  final SignEditorialPalette palette;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg) = switch (status) {
      IslGestureValidationStatus.verifiedIsl => (
        palette.successSurface,
        palette.successBorder,
        palette.onSuccessSurface,
      ),
      IslGestureValidationStatus.pendingReviewDraft => (
        palette.accentSurface,
        palette.accentBorder,
        palette.onAccentSurface,
      ),
      IslGestureValidationStatus.demoTestOnly => (
        palette.secondaryBackground,
        palette.border,
        palette.textPrimary,
      ),
      IslGestureValidationStatus.fingerspellingFallback => (
        palette.accentSurface,
        palette.accentBorder,
        palette.onAccentSurface,
      ),
      IslGestureValidationStatus.unsupported => (
        palette.accentSurface,
        palette.accentBorder,
        palette.onAccentSurface,
      ),
    };

    return EditorialPillBadge(
      label: status.label,
      backgroundColor: palette.highContrast ? palette.cardBackground : bg,
      foregroundColor: palette.highContrast ? palette.textPrimary : fg,
      borderColor: palette.highContrast ? palette.border : border,
      borderWidth: palette.borderWidth,
      textScale: textScale,
    );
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
    required this.height,
    this.liveRendererView,
  });

  final SignAvatarPlaybackState state;
  final SignEditorialPalette palette;
  final bool reduceMotion;
  final double textScale;
  final double height;
  final Widget? liveRendererView;

  @override
  Widget build(BuildContext context) {
    final isSigning = state.status == SignAvatarPlaybackStatus.playing;
    final isLoading = state.status == SignAvatarPlaybackStatus.loading;
    final stageBg = palette.highContrast
        ? palette.cardBackground
        : palette.background;

    if (liveRendererView != null) {
      return Container(
        height: height,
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
            IgnorePointer(child: liveRendererView!),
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
                        fontSize: 14 * textScale,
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

    final placeholderHeight = (height * 0.72).clamp(212.0, 320.0);
    final figure = SizedBox(
      height: placeholderHeight,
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
                    ? (state.status ==
                                  SignAvatarPlaybackStatus
                                      .unsupportedFallback ||
                              !state.activeToken!.isSupported
                          ? 'No animation available: ${state.activeToken!.gloss}'
                          : 'ISL Gloss: ${state.activeToken!.gloss}')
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
        color: palette.highContrast
            ? palette.cardBackground
            : palette.secondaryBackground,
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

    final headCenter = Offset(centerX, 38);
    canvas.drawCircle(headCenter, 19, bodyPaint);
    canvas.drawCircle(headCenter, 19, strokePaint);

    final torsoRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(centerX, 94), width: 68, height: 68),
      const Radius.circular(18),
    );
    canvas.drawRRect(torsoRect, bodyPaint);
    canvas.drawRRect(torsoRect, strokePaint);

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
        'Enter a word, sentence or message and tap Translate to Sign to animate the 3D ISL avatar.',
        style: SignEditorialTheme.bodyMutedStyle(palette, textScale, size: 13),
      );
    }

    final pct = (state.progress.clamp(0.0, 1.0) * 100).round();
    final isTokenUnsupported =
        state.status == SignAvatarPlaybackStatus.unsupportedFallback ||
        !token.isSupported;
    final isOnlyFallback =
        state.status == SignAvatarPlaybackStatus.unsupportedFallback &&
        state.progress == 0.0 &&
        state.totalTokens > 0;

    return Row(
      children: [
        Expanded(
          child: Text(
            isTokenUnsupported
                ? 'Unsupported ISL gesture: ${token.gloss}'
                : 'Active Gloss: ${token.gloss}',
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
            label: isOnlyFallback
                ? '0 animated / ${state.totalTokens} requested'
                : '${state.activeIndex + 1} / ${state.totalTokens} · $pct%',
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
                'No licensed, validated ISL animation is available for "${token.gloss}". No gesture was performed on the avatar.',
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

class _PendingReviewAttributionCard extends StatelessWidget {
  const _PendingReviewAttributionCard({
    required this.draft,
    required this.palette,
    required this.textScale,
  });

  final PendingReviewDraft draft;
  final SignEditorialPalette palette;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final bg = palette.highContrast
        ? palette.cardBackground
        : palette.accentSurface;
    final border = palette.highContrast ? palette.border : palette.accentBorder;
    final fg = palette.highContrast
        ? palette.textPrimary
        : palette.onAccentSurface;

    return Semantics(
      container: true,
      liveRegion: true,
      label:
          '${draft.reviewBannerLabel}. Draft preview for ${draft.gloss}. '
          '${draft.attribution}',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
          border: Border.all(color: border, width: palette.borderWidth),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.fact_check_outlined, size: 19, color: fg),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draft.reviewBannerLabel,
                    style: TextStyle(
                      fontSize: 13.5 * textScale,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    draft.attribution,
                    style: TextStyle(
                      fontSize: 12 * textScale,
                      height: 1.38,
                      color: fg,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Motion notes: ${draft.missingHandFramesNote}',
                    style: TextStyle(
                      fontSize: 11.5 * textScale,
                      height: 1.35,
                      color: palette.highContrast
                          ? palette.textPrimary
                          : palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
