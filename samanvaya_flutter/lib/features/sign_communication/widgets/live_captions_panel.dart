// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/feature_view_status.dart';
import '../providers/captions_controller.dart';
import '../theme/sign_editorial_theme.dart';
import 'communication_status_banner.dart';
import 'editorial_ui_primitives.dart';

/// Live speech-to-text captions view with quick typed text-to-speech reply.
class LiveCaptionsPanel extends StatefulWidget {
  const LiveCaptionsPanel({super.key, required this.controller});

  final CaptionsController controller;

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

        final transcriptCard = _buildTranscriptCard(
          ctrl: ctrl,
          palette: palette,
          scale: scale,
        );
        final replyCard = _buildReplyCard(
          ctrl: ctrl,
          palette: palette,
          scale: scale,
        );
        final sessionBrief = cfg.simplifiedLayout
            ? null
            : EditorialDarkBriefCard(
                palette: palette,
                eyebrow: 'SESSION BRIEF',
                title: ctrl.isListening
                    ? 'Live Transcription Active'
                    : 'Ephemeral Caption Studio',
                textScale: scale,
                metrics: [
                  (
                    label: 'Speech Locale',
                    value: cfg.effectiveLocale.toUpperCase(),
                  ),
                  (
                    label: 'Captured Lines',
                    value: '${ctrl.finalSegments.length}',
                  ),
                  (label: 'Storage Policy', value: 'None (Ephemeral)'),
                ],
                tags: const ['Accessible Captions', 'Coordinated Audio'],
              );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 880;
            return SingleChildScrollView(
              padding: EdgeInsets.all(palette.pagePadding),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1180),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      CommunicationStatusBanner(
                        stateInfo: ctrl.statusInfo,
                        highContrast: cfg.highContrast,
                        sensoryFriendlyMode: cfg.sensoryFriendlyMode,
                        textScale: scale,
                        onRetry: ctrl.startListening,
                      ),
                      if (ctrl.statusInfo.message != null &&
                          ctrl.statusInfo.message!.isNotEmpty)
                        SizedBox(height: palette.itemSpacing),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: transcriptCard),
                            SizedBox(width: palette.sectionSpacing),
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  replyCard,
                                  if (sessionBrief != null) ...[
                                    SizedBox(height: palette.itemSpacing + 4),
                                    sessionBrief,
                                  ],
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        transcriptCard,
                        SizedBox(height: palette.itemSpacing + 4),
                        replyCard,
                        if (sessionBrief != null) ...[
                          SizedBox(height: palette.itemSpacing + 4),
                          sessionBrief,
                        ],
                      ],
                    ],
                  ),
                ),
              ),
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
  }) {
    final cfg = ctrl.config;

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
            title: ctrl.isSimulated
                ? 'Simulated Captions (Demo)'
                : 'Real-Time Captions',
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
          SizedBox(height: palette.itemSpacing + 2),
          if (!cfg.captionsEnabled)
            Container(
              padding: const EdgeInsets.all(16),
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
                  fontSize: 15 * scale,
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
                FilledButton.icon(
                  onPressed: ctrl.statusInfo.status == SignFeatureStatus.loading
                      ? null
                      : ctrl.toggleListening,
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
                OutlinedButton.icon(
                  onPressed: ctrl.hasCaptions ? ctrl.clearCaptions : null,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Clear'),
                ),
              ],
            ),
            SizedBox(height: palette.itemSpacing + 4),
            Semantics(
              container: true,
              liveRegion: true,
              label: 'Live Captions Transcript',
              child: Container(
                constraints: const BoxConstraints(minHeight: 220),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: palette.highContrast
                      ? palette.cardBackground
                      : palette.background,
                  borderRadius: BorderRadius.circular(
                    SignEditorialPalette.radiusStage,
                  ),
                  border: Border.all(
                    color: palette.border,
                    width: palette.borderWidth,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: ctrl.isListening
                                ? (palette.highContrast
                                      ? palette.textPrimary
                                      : palette.successAccent)
                                : palette.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ctrl.isListening
                                ? (ctrl.isSimulated
                                      ? 'PLAYING SIMULATED CAPTIONS'
                                      : 'STREAMING SPEECH')
                                : (ctrl.isSimulated
                                      ? 'SIMULATED TRANSCRIPT STAGE'
                                      : 'TRANSCRIPT STAGE'),
                            style: SignEditorialTheme.eyebrowStyle(
                              palette,
                              scale,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (!ctrl.hasCaptions)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 42),
                        child: Text(
                          ctrl.isListening
                              ? (ctrl.isSimulated
                                    ? 'Playing demo captions...'
                                    : 'Listening for speech...')
                              : (ctrl.isSimulated
                                    ? 'Tap "Start Listening" to preview simulated captions.'
                                    : 'Tap "Start Listening" to stream live captions.'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16.5 * scale,
                            height: 1.45,
                            color: palette.textSecondary,
                          ),
                        ),
                      )
                    else ...[
                      for (final segment in ctrl.finalSegments)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            segment.text,
                            style: TextStyle(
                              fontSize: 19 * scale,
                              height: 1.42,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                      if (ctrl.activeInterimSegment != null)
                        Text(
                          ctrl.activeInterimSegment!.text,
                          style: TextStyle(
                            fontSize: 19 * scale,
                            height: 1.42,
                            fontStyle: FontStyle.italic,
                            color: palette.highContrast
                                ? palette.textPrimary
                                : palette.accent,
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
  }) {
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
          ),
          SizedBox(height: palette.itemSpacing + 2),
          TextField(
            controller: _replyController,
            minLines: 2,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onChanged: ctrl.setTypedMessage,
            onSubmitted: (value) => ctrl.speakTypedMessage(value),
            decoration: const InputDecoration(
              hintText: 'Type a message to speak aloud...',
            ),
          ),
          SizedBox(height: palette.itemSpacing + 2),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _replyController.text.trim().isEmpty
                    ? null
                    : () => ctrl.speakTypedMessage(_replyController.text),
                icon: const Icon(Icons.volume_up_rounded, size: 18),
                label: const Text('Speak Reply'),
              ),
              OutlinedButton.icon(
                onPressed: ctrl.stopSpeaking,
                icon: const Icon(Icons.stop_rounded, size: 18),
                label: const Text('Stop Audio'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
