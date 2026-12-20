// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/feature_view_status.dart';
import '../providers/captions_controller.dart';
import '../theme/sign_editorial_theme.dart';
import 'communication_status_banner.dart';
import 'editorial_ui_primitives.dart';

/// Live speech-to-text captions view paired with an equally prominent typed
/// text-to-speech reply panel.
///
/// Contains strictly two main workspace cards (no decorative statistics or
/// session-brief card) and never inserts fabricated sample sentences.
class LiveCaptionsPanel extends StatefulWidget {
  const LiveCaptionsPanel({
    super.key,
    required this.controller,
    this.embedded = false,
    this.stackConversationLayout = false,
  });

  final CaptionsController controller;
  final bool embedded;

  /// When `true` (dedicated Live Captions page), stacks a spacious full-width
  /// transcript stage above the Typed Reply conversation panel with larger
  /// readable transcript typography.
  final bool stackConversationLayout;

  @override
  State<LiveCaptionsPanel> createState() => _LiveCaptionsPanelState();
}

class _LiveCaptionsPanelState extends State<LiveCaptionsPanel> {
  late final TextEditingController _replyController;

  @override
  void initState() {
    super.initState();
    _replyController = TextEditingController(
      text: widget.controller.typedMessage,
    );
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final cfg = ctrl.config;
        final scale = cfg.clampedTextScale;
        final palette = SignEditorialPalette.resolve(
          config: cfg,
          brightness: Theme.of(context).brightness,
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isSideBySide =
                !widget.stackConversationLayout && constraints.maxWidth >= 880;
            final transcriptCard = _buildTranscriptCard(
              ctrl: ctrl,
              palette: palette,
              scale: scale,
              isWide: isSideBySide || widget.stackConversationLayout,
            );
            final replyCard = _buildReplyCard(
              ctrl: ctrl,
              palette: palette,
              scale: scale,
              isWide: isSideBySide || widget.stackConversationLayout,
            );

            final content = Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: widget.stackConversationLayout ? 1120 : 1180,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CommunicationStatusBanner(
                      stateInfo: ctrl.statusInfo,
                      highContrast: cfg.highContrast,
                      sensoryFriendlyMode: cfg.sensoryFriendlyMode,
                      textScale: scale,
                      onRetry: cfg.captionsEnabled ? ctrl.startListening : null,
                    ),
                    if (ctrl.statusInfo.message != null &&
                        ctrl.statusInfo.message!.isNotEmpty)
                      SizedBox(height: palette.itemSpacing),
                    if (isSideBySide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: transcriptCard),
                          SizedBox(width: palette.sectionSpacing),
                          Expanded(child: replyCard),
                        ],
                      )
                    else ...[
                      transcriptCard,
                      SizedBox(height: palette.sectionSpacing),
                      replyCard,
                    ],
                  ],
                ),
              ),
            );
            if (widget.embedded) {
              return content;
            }
            return SingleChildScrollView(
              padding: EdgeInsets.all(palette.pagePadding),
              child: content,
            );
          },
        );
      },
    );
  }

  Widget _buildTranscriptCard({
    required CaptionsController ctrl,
    required SignEditorialPalette palette,
    required double scale,
    required bool isWide,
  }) {
    final cfg = ctrl.config;
    final listeningBadge = _resolveListeningBadge(ctrl, palette, scale);

    return EditorialCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EditorialSectionHeader(
            palette: palette,
            eyebrow: ctrl.isSimulated
                ? 'SIMULATED SPEECH-TO-TEXT (DEMO)'
                : 'LIVE SPEECH-TO-TEXT',
            title: 'Real-Time Captions',
            textScale: scale,
          ),
          if (!cfg.simplifiedLayout || ctrl.isSimulated) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (ctrl.isSimulated)
                  EditorialPillBadge(
                    label: 'Simulated · No Mic',
                    backgroundColor: palette.highContrast
                        ? palette.cardBackground
                        : palette.accentSurface,
                    foregroundColor: palette.highContrast
                        ? palette.textPrimary
                        : palette.onAccentSurface,
                    borderColor: palette.highContrast
                        ? palette.border
                        : palette.accentBorder,
                    borderWidth: palette.borderWidth,
                    icon: Icons.science_outlined,
                    textScale: scale,
                  ),
                if (!cfg.simplifiedLayout)
                  EditorialPillBadge(
                    label: 'Ephemeral · Not Saved',
                    backgroundColor: palette.secondaryBackground,
                    foregroundColor: palette.textPrimary,
                    borderColor: palette.border,
                    borderWidth: palette.borderWidth,
                    icon: Icons.lock_outline_rounded,
                    textScale: scale,
                  ),
              ],
            ),
          ],
          if (ctrl.isSimulated) ...[
            const SizedBox(height: 8),
            Text(
              'Microphone speech recognition is not yet connected. Tapping '
              '"Start Listening" plays a scripted demo transcript only; '
              'no audio is recorded or sent.',
              style: SignEditorialTheme.bodyMutedStyle(
                palette,
                scale,
                size: 12.5,
              ),
            ),
          ],
          SizedBox(height: palette.itemSpacing + 4),
          if (!cfg.captionsEnabled)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: palette.highContrast
                    ? palette.cardBackground
                    : palette.accentSurface,
                borderRadius: BorderRadius.circular(
                  SignEditorialPalette.radiusInput,
                ),
                border: Border.all(
                  color: palette.highContrast
                      ? palette.border
                      : palette.accentBorder,
                  width: palette.borderWidth,
                ),
              ),
              child: Text(
                'Live captions are currently disabled in accessibility preferences.',
                style: TextStyle(
                  fontSize: 15.5 * scale,
                  fontWeight: FontWeight.w600,
                  color: palette.highContrast
                      ? palette.textPrimary
                      : palette.onAccentSurface,
                ),
              ),
            )
          else ...[
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  button: true,
                  label: ctrl.isListening
                      ? 'Stop listening for live captions'
                      : 'Start listening for live captions',
                  child: FilledButton.icon(
                    onPressed:
                        ctrl.statusInfo.status == SignFeatureStatus.loading
                        ? null
                        : ctrl.toggleListening,
                    style: FilledButton.styleFrom(
                      minimumSize: Size(164, palette.minTouchTarget),
                    ),
                    icon: Icon(
                      ctrl.isListening
                          ? Icons.mic_off_rounded
                          : Icons.mic_rounded,
                      size: 19,
                    ),
                    label: Text(
                      ctrl.isListening ? 'Stop Listening' : 'Start Listening',
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Clear live captions transcript',
                  child: OutlinedButton.icon(
                    onPressed: ctrl.hasCaptions ? ctrl.clearCaptions : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(104, palette.minTouchTarget),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: const Text('Clear'),
                  ),
                ),
                listeningBadge,
              ],
            ),
            SizedBox(height: palette.itemSpacing + 6),
            Semantics(
              container: true,
              liveRegion: true,
              label: 'Live Captions Transcript',
              child: Container(
                constraints: BoxConstraints(
                  minHeight: widget.stackConversationLayout
                      ? (MediaQuery.sizeOf(context).width < 600 ? 240 : 400)
                      : (isWide ? 360 : (widget.embedded ? 280 : 240)),
                ),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: palette.highContrast
                      ? palette.cardBackground
                      : palette.background,
                  borderRadius: BorderRadius.circular(
                    SignEditorialPalette.radiusStage,
                  ),
                  border: Border.all(
                    color: ctrl.isListening
                        ? (palette.highContrast
                              ? palette.textPrimary
                              : palette.successBorder)
                        : palette.border,
                    width: ctrl.isListening && !palette.highContrast
                        ? 1.5
                        : palette.borderWidth,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          ctrl.isListening
                              ? Icons.graphic_eq_rounded
                              : Icons.subtitles_outlined,
                          size: 16,
                          color: ctrl.isListening
                              ? (palette.highContrast
                                    ? palette.textPrimary
                                    : palette.successAccent)
                              : palette.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ctrl.isListening
                                ? (ctrl.isSimulated
                                      ? 'PLAYING SIMULATED CAPTIONS'
                                      : 'STREAMING LIVE SPEECH')
                                : (ctrl.isSimulated
                                      ? 'SIMULATED TRANSCRIPT STAGE'
                                      : 'LIVE TRANSCRIPT'),
                            style: SignEditorialTheme.eyebrowStyle(
                              palette,
                              scale,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (!ctrl.hasCaptions)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: isWide ? 74 : 42,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              ctrl.isListening
                                  ? Icons.hearing_rounded
                                  : Icons.mic_none_rounded,
                              size: 32,
                              color: palette.textSecondary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              ctrl.isListening
                                  ? (ctrl.isSimulated
                                        ? 'Playing demo captions...'
                                        : 'Listening for speech...')
                                  : 'Your captions will appear here when you start listening.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 18 * scale,
                                height: 1.45,
                                fontWeight: FontWeight.w500,
                                color: palette.textPrimary,
                              ),
                            ),
                            if (ctrl.isMockSpeechService &&
                                !ctrl.isListening) ...[
                              const SizedBox(height: 10),
                              Text(
                                'Mock/demo speech service active — live microphone recognition is not connected yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5 * scale,
                                  height: 1.4,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      )
                    else ...[
                      for (final segment in ctrl.finalSegments)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Text(
                            segment.text,
                            style: TextStyle(
                              fontSize:
                                  (widget.stackConversationLayout
                                      ? 22.0
                                      : 20.5) *
                                  scale,
                              height: 1.5,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                      if (ctrl.activeInterimSegment != null)
                        Semantics(
                          label:
                              'Interim caption: ${ctrl.activeInterimSegment!.text}',
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              EditorialPillBadge(
                                label: 'Interim',
                                backgroundColor: palette.accentSurface,
                                foregroundColor: palette.onAccentSurface,
                                borderColor: palette.accentBorder,
                                borderWidth: palette.borderWidth,
                                textScale: scale,
                              ),
                              Text(
                                ctrl.activeInterimSegment!.text,
                                style: TextStyle(
                                  fontSize: 20.5 * scale,
                                  height: 1.45,
                                  fontStyle: FontStyle.italic,
                                  color: palette.highContrast
                                      ? palette.textPrimary
                                      : palette.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReplyCard({
    required CaptionsController ctrl,
    required SignEditorialPalette palette,
    required double scale,
    required bool isWide,
  }) {
    final isAudioBusy = ctrl.isSpeaking || ctrl.isPreparingSpeech;
    final hasText = _replyController.text.trim().isNotEmpty;
    final audioBadge = _resolveAudioBadge(ctrl, palette, scale);

    return EditorialCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EditorialSectionHeader(
            palette: palette,
            eyebrow: 'VOICE SYNTHESIS',
            title: 'Typed Reply (Text-to-Speech)',
            textScale: scale,
            trailing: audioBadge,
          ),
          SizedBox(height: palette.itemSpacing + 4),
          Text(
            'Type a message below to have it spoken aloud using SAMANVAYA coordinated audio.',
            style: TextStyle(
              fontSize: 13.5 * scale,
              height: 1.4,
              color: palette.textSecondary,
            ),
          ),
          SizedBox(height: palette.itemSpacing + 2),
          Semantics(
            textField: true,
            label: 'Typed reply message to speak aloud',
            child: TextField(
              controller: _replyController,
              minLines: isWide ? 10 : 5,
              maxLines: 14,
              textInputAction: TextInputAction.newline,
              style: TextStyle(
                fontSize: 17 * scale,
                height: 1.45,
                color: palette.textPrimary,
              ),
              onChanged: ctrl.setTypedMessage,
              decoration: const InputDecoration(
                hintText: 'Type a message to speak aloud...',
                alignLabelWithHint: true,
                contentPadding: EdgeInsets.all(18),
              ),
            ),
          ),
          SizedBox(height: palette.itemSpacing + 6),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                button: true,
                label: isAudioBusy
                    ? 'Speaking typed reply'
                    : 'Speak typed reply aloud',
                child: FilledButton.icon(
                  onPressed: (!hasText || isAudioBusy)
                      ? null
                      : () => ctrl.speakTypedMessage(_replyController.text),
                  style: FilledButton.styleFrom(
                    minimumSize: Size(156, palette.minTouchTarget),
                  ),
                  icon: isAudioBusy
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: palette.textSecondary,
                          ),
                        )
                      : const Icon(Icons.volume_up_rounded, size: 19),
                  label: Text(
                    ctrl.isSpeaking
                        ? 'Speaking...'
                        : (ctrl.isPreparingSpeech
                              ? 'Starting...'
                              : 'Speak Reply'),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: 'Stop spoken reply audio',
                child: OutlinedButton.icon(
                  onPressed: isAudioBusy ? ctrl.stopSpeaking : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size(134, palette.minTouchTarget),
                  ),
                  icon: const Icon(Icons.stop_rounded, size: 18),
                  label: const Text('Stop Audio'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resolveListeningBadge(
    CaptionsController ctrl,
    SignEditorialPalette palette,
    double scale,
  ) {
    final (label, icon, bg, fg, border, dot) = switch ((
      ctrl.isListening,
      ctrl.statusInfo.status,
      ctrl.isMockSpeechService,
    )) {
      (true, _, _) => (
        'Listening',
        Icons.mic_rounded,
        palette.successSurface,
        palette.onSuccessSurface,
        palette.successBorder,
        palette.successAccent,
      ),
      (_, SignFeatureStatus.unavailable, _) => (
        'Unavailable',
        Icons.info_outline_rounded,
        palette.accentSurface,
        palette.onAccentSurface,
        palette.accentBorder,
        palette.accent,
      ),
      (_, SignFeatureStatus.error, _) => (
        'Error',
        Icons.error_outline_rounded,
        palette.errorSurface,
        palette.onErrorSurface,
        palette.errorBorder,
        palette.errorAccent,
      ),
      (_, _, true) => (
        'Mock Mode · Idle',
        Icons.science_outlined,
        palette.secondaryBackground,
        palette.textPrimary,
        palette.border,
        palette.accent,
      ),
      _ => (
        'Ready',
        Icons.mic_none_rounded,
        palette.secondaryBackground,
        palette.textPrimary,
        palette.border,
        palette.successAccent,
      ),
    };

    return Semantics(
      label: 'Caption status: $label',
      child: EditorialPillBadge(
        label: label,
        backgroundColor: palette.highContrast ? palette.cardBackground : bg,
        foregroundColor: palette.highContrast ? palette.textPrimary : fg,
        borderColor: palette.highContrast ? palette.border : border,
        borderWidth: palette.borderWidth,
        icon: icon,
        dotColor: palette.highContrast ? palette.textPrimary : dot,
        textScale: scale,
      ),
    );
  }

  Widget _resolveAudioBadge(
    CaptionsController ctrl,
    SignEditorialPalette palette,
    double scale,
  ) {
    final (label, icon, bg, fg, border, dot) = ctrl.isSpeaking
        ? (
            'Speaking',
            Icons.graphic_eq_rounded,
            palette.successSurface,
            palette.onSuccessSurface,
            palette.successBorder,
            palette.successAccent,
          )
        : ctrl.isPreparingSpeech
        ? (
            'Starting Audio',
            Icons.hourglass_top_rounded,
            palette.accentSurface,
            palette.onAccentSurface,
            palette.accentBorder,
            palette.accent,
          )
        : (
            'Audio Ready',
            Icons.volume_up_outlined,
            palette.secondaryBackground,
            palette.textPrimary,
            palette.border,
            palette.textSecondary,
          );

    return Semantics(
      label: 'Speech output status: $label',
      child: EditorialPillBadge(
        label: label,
        backgroundColor: palette.highContrast ? palette.cardBackground : bg,
        foregroundColor: palette.highContrast ? palette.textPrimary : fg,
        borderColor: palette.highContrast ? palette.border : border,
        borderWidth: palette.borderWidth,
        icon: icon,
        dotColor: palette.highContrast ? palette.textPrimary : dot,
        textScale: scale,
      ),
    );
  }
}
