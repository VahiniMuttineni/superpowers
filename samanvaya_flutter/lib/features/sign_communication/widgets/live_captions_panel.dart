// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/feature_view_status.dart';
import '../providers/captions_controller.dart';
import 'communication_status_banner.dart';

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
        final colors = Theme.of(context).colorScheme;
        final borderColor = cfg.highContrast
            ? colors.onSurface
            : colors.outlineVariant;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CommunicationStatusBanner(
                stateInfo: ctrl.statusInfo,
                highContrast: cfg.highContrast,
                textScale: scale,
                onRetry: ctrl.startListening,
              ),
              if (ctrl.statusInfo.message != null &&
                  ctrl.statusInfo.message!.isNotEmpty)
                const SizedBox(height: 12),
              if (!cfg.captionsEnabled)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cfg.highContrast
                        ? colors.surface
                        : colors.tertiaryContainer,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: borderColor,
                      width: cfg.highContrast ? 2 : 1,
                    ),
                  ),
                  child: Text(
                    'Live captions are currently disabled in accessibility preferences.',
                    style: TextStyle(
                      fontSize: 15 * scale,
                      fontWeight: FontWeight.w600,
                      color: cfg.highContrast
                          ? colors.onSurface
                          : colors.onTertiaryContainer,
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
                      onPressed:
                          ctrl.statusInfo.status == SignFeatureStatus.loading
                          ? null
                          : ctrl.toggleListening,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(168, 48),
                      ),
                      icon: Icon(ctrl.isListening ? Icons.mic_off : Icons.mic),
                      label: Text(
                        ctrl.isListening ? 'Stop Listening' : 'Start Listening',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: ctrl.hasCaptions ? ctrl.clearCaptions : null,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(112, 48),
                      ),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Clear'),
                    ),
                    if (!cfg.simplifiedLayout)
                      Chip(
                        avatar: const Icon(Icons.lock_outline, size: 16),
                        label: Text(
                          'Ephemeral · Not Saved',
                          style: TextStyle(fontSize: 12 * scale),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Semantics(
                  container: true,
                  liveRegion: true,
                  label: 'Live Captions Transcript',
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 190),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cfg.highContrast
                          ? colors.surface
                          : cfg.sensoryFriendlyMode
                          ? colors.surfaceContainerLow
                          : colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: borderColor,
                        width: cfg.highContrast ? 2.5 : 1.2,
                      ),
                    ),
                    child: !ctrl.hasCaptions
                        ? Center(
                            child: Text(
                              ctrl.isListening
                                  ? 'Listening for speech...'
                                  : 'Tap "Start Listening" to stream live captions.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 17 * scale,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final segment in ctrl.finalSegments)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Text(
                                    segment.text,
                                    style: TextStyle(
                                      fontSize: 19 * scale,
                                      height: 1.4,
                                      fontWeight: FontWeight.w600,
                                      color: colors.onSurface,
                                    ),
                                  ),
                                ),
                              if (ctrl.activeInterimSegment != null)
                                Text(
                                  ctrl.activeInterimSegment!.text,
                                  style: TextStyle(
                                    fontSize: 19 * scale,
                                    height: 1.4,
                                    fontStyle: FontStyle.italic,
                                    color: cfg.highContrast
                                        ? colors.onSurface
                                        : colors.primary,
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cfg.highContrast
                      ? colors.surface
                      : colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: borderColor,
                    width: cfg.highContrast ? 2 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Typed Reply (Text-to-Speech)',
                      style: TextStyle(
                        fontSize: 15 * scale,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _replyController,
                      minLines: 1,
                      maxLines: 3,
                      textInputAction: TextInputAction.send,
                      onChanged: ctrl.setTypedMessage,
                      onSubmitted: (value) => ctrl.speakTypedMessage(value),
                      decoration: const InputDecoration(
                        hintText: 'Type a message to speak aloud...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: _replyController.text.trim().isEmpty
                              ? null
                              : () => ctrl.speakTypedMessage(
                                  _replyController.text,
                                ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(150, 48),
                          ),
                          icon: const Icon(Icons.volume_up),
                          label: const Text('Speak Reply'),
                        ),
                        OutlinedButton.icon(
                          onPressed: ctrl.stopSpeaking,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(120, 48),
                          ),
                          icon: const Icon(Icons.stop),
                          label: const Text('Stop Audio'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
