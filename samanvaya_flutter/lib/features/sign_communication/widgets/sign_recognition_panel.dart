// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/feature_view_status.dart';
import '../providers/sign_to_speech_controller.dart';
import 'communication_status_banner.dart';

/// Limited camera-based ISL gesture recognition and spoken output panel.
class SignRecognitionPanel extends StatelessWidget {
  const SignRecognitionPanel({super.key, required this.controller});

  final SignToSpeechController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final cfg = controller.config;
        final scale = cfg.clampedTextScale;
        final colors = Theme.of(context).colorScheme;
        final borderColor = cfg.highContrast
            ? colors.onSurface
            : colors.outlineVariant;
        final latest = controller.latestResult;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CommunicationStatusBanner(
                stateInfo: controller.statusInfo,
                highContrast: cfg.highContrast,
                textScale: scale,
                onRetry: controller.startRecognition,
              ),
              if (controller.statusInfo.message != null &&
                  controller.statusInfo.message!.isNotEmpty)
                const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cfg.highContrast
                      ? colors.surface
                      : colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderColor,
                    width: cfg.highContrast ? 2.5 : 1.2,
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      controller.isRecognizing
                          ? Icons.videocam
                          : Icons.videocam_outlined,
                      size: 48,
                      color: cfg.highContrast
                          ? colors.onSurface
                          : colors.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      controller.isRecognizing
                          ? 'Camera Gesture Feed Active (Mock Mode · Ephemeral)'
                          : 'Limited ISL Gesture Recognition (Mock Camera)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16 * scale,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Detects ${controller.supportedGestures.length} starter ISL gestures only. Camera frames are never saved.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13 * scale,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed:
                              controller.statusInfo.status ==
                                  SignFeatureStatus.loading
                              ? null
                              : controller.toggleRecognition,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(176, 48),
                          ),
                          icon: Icon(
                            controller.isRecognizing
                                ? Icons.stop_circle_outlined
                                : Icons.play_circle_outline,
                          ),
                          label: Text(
                            controller.isRecognizing
                                ? 'Stop Recognition'
                                : 'Start Recognition',
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: controller.recentDetections.isNotEmpty
                              ? controller.clearHistory
                              : null,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(110, 48),
                          ),
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Clear'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Auto-speak recognized gestures',
                          style: TextStyle(fontSize: 14 * scale),
                        ),
                        value: controller.autoSpeak,
                        onChanged: controller.setAutoSpeak,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (latest != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cfg.highContrast
                          ? colors.surface
                          : latest.isSupported
                          ? colors.primaryContainer
                          : colors.tertiaryContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: borderColor,
                        width: cfg.highContrast ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                latest.isSupported
                                    ? 'Recognized ISL Sign: ${latest.gloss}'
                                    : 'Unsupported or Unclear Gesture',
                                style: TextStyle(
                                  fontSize: 16 * scale,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Chip(
                              label: Text(
                                '${(latest.confidence * 100).round()}%',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          latest.isSupported
                              ? latest.text
                              : 'Not matched in starter ISL vocabulary. No translation guessed.',
                          style: TextStyle(fontSize: 15 * scale),
                        ),
                        if (latest.isSupported) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: controller.speakLatestRecognized,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(144, 48),
                                ),
                                icon: const Icon(Icons.volume_up),
                                label: const Text('Speak Aloud'),
                              ),
                              OutlinedButton.icon(
                                onPressed: controller.stopSpeaking,
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(120, 48),
                                ),
                                icon: const Icon(Icons.stop),
                                label: const Text('Stop Audio'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                'Supported Starter ISL Gestures',
                style: TextStyle(
                  fontSize: 14 * scale,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final gesture in controller.supportedGestures)
                    Chip(label: Text(gesture)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
