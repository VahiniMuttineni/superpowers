// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/feature_view_status.dart';
import '../models/sign_recognition_result.dart';
import '../providers/sign_to_speech_controller.dart';
import '../theme/sign_editorial_theme.dart';
import 'communication_status_banner.dart';
import 'editorial_ui_primitives.dart';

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
        final palette = SignEditorialPalette.resolve(
          config: cfg,
          brightness: Theme.of(context).brightness,
        );
        final latest = controller.latestResult;

        final captureCard = _buildCaptureCard(palette: palette, scale: scale);
        final vocabularyCard = _buildVocabularyCard(
          palette: palette,
          scale: scale,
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
                        stateInfo: controller.statusInfo,
                        highContrast: cfg.highContrast,
                        sensoryFriendlyMode: cfg.sensoryFriendlyMode,
                        textScale: scale,
                        onRetry: controller.startRecognition,
                      ),
                      if (controller.statusInfo.message != null &&
                          controller.statusInfo.message!.isNotEmpty)
                        SizedBox(height: palette.itemSpacing),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 6, child: captureCard),
                            SizedBox(width: palette.sectionSpacing),
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (latest != null) ...[
                                    _buildResultCard(
                                      latest: latest,
                                      palette: palette,
                                      scale: scale,
                                    ),
                                    SizedBox(height: palette.itemSpacing + 4),
                                  ],
                                  vocabularyCard,
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        captureCard,
                        if (latest != null) ...[
                          SizedBox(height: palette.itemSpacing + 4),
                          _buildResultCard(
                            latest: latest,
                            palette: palette,
                            scale: scale,
                          ),
                        ],
                        SizedBox(height: palette.itemSpacing + 4),
                        vocabularyCard,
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

  Widget _buildCaptureCard({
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
            eyebrow: 'CAMERA SIGN RECOGNITION · EPHEMERAL',
            title: 'Sign-to-Speech Capture',
            textScale: scale,
            trailing: EditorialPillBadge(
              label: controller.isRecognizing ? 'Feed Active' : 'Standby',
              backgroundColor: palette.highContrast
                  ? palette.cardBackground
                  : controller.isRecognizing
                  ? palette.successSurface
                  : palette.secondaryBackground,
              foregroundColor: palette.highContrast
                  ? palette.textPrimary
                  : controller.isRecognizing
                  ? palette.onSuccessSurface
                  : palette.textPrimary,
              borderColor: palette.highContrast
                  ? palette.border
                  : controller.isRecognizing
                  ? palette.successBorder
                  : palette.border,
              borderWidth: palette.borderWidth,
              dotColor: palette.highContrast
                  ? palette.textPrimary
                  : controller.isRecognizing
                  ? palette.successAccent
                  : palette.textSecondary,
              textScale: scale,
            ),
          ),
          SizedBox(height: palette.itemSpacing + 4),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: palette.highContrast
                  ? palette.cardBackground
                  : palette.secondaryBackground,
              borderRadius: BorderRadius.circular(
                SignEditorialPalette.radiusStage,
              ),
              border: Border.all(
                color: palette.border,
                width: palette.borderWidth,
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: palette.cardBackground,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: palette.border,
                      width: palette.borderWidth,
                    ),
                  ),
                  child: Icon(
                    controller.isRecognizing
                        ? Icons.videocam_rounded
                        : Icons.videocam_outlined,
                    size: 30,
                    color: palette.highContrast
                        ? palette.textPrimary
                        : controller.isRecognizing
                        ? palette.successAccent
                        : palette.buttonPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  controller.isRecognizing
                      ? 'Camera Gesture Feed Active (Mock Mode · Ephemeral)'
                      : 'Limited ISL Gesture Recognition (Mock Camera)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16 * scale,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Detects ${controller.supportedGestures.length} starter ISL gestures only. Camera frames are never saved.',
                  textAlign: TextAlign.center,
                  style: SignEditorialTheme.bodyMutedStyle(
                    palette,
                    scale,
                    size: 13,
                  ),
                ),
                const SizedBox(height: 16),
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
                      icon: Icon(
                        controller.isRecognizing
                            ? Icons.stop_circle_outlined
                            : Icons.play_circle_outline_rounded,
                        size: 19,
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
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Clear'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: palette.itemSpacing + 2),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Auto-speak recognized gestures',
                style: TextStyle(
                  fontSize: 14 * scale,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
              value: controller.autoSpeak,
              onChanged: controller.setAutoSpeak,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard({
    required SignRecognitionResult latest,
    required SignEditorialPalette palette,
    required double scale,
  }) {
    final supported = latest.isSupported;
    final cardColor = palette.highContrast
        ? palette.cardBackground
        : supported
        ? palette.cardBackground
        : palette.accentSurface;
    final cardBorder = palette.highContrast
        ? palette.border
        : supported
        ? palette.border
        : palette.accentBorder;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.all(palette.cardPadding),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusCard),
          border: Border.all(color: cardBorder, width: palette.borderWidth),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'DETECTED SIGN OUTPUT',
              style: SignEditorialTheme.eyebrowStyle(palette, scale),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    supported
                        ? 'Recognized ISL Sign: ${latest.gloss}'
                        : 'Unsupported or Unclear Gesture',
                    style: TextStyle(
                      fontSize: 16.5 * scale,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                EditorialPillBadge(
                  label: '${(latest.confidence * 100).round()}%',
                  backgroundColor: palette.highContrast
                      ? palette.cardBackground
                      : supported
                      ? palette.successSurface
                      : palette.cardBackground,
                  foregroundColor: palette.highContrast
                      ? palette.textPrimary
                      : supported
                      ? palette.onSuccessSurface
                      : palette.onAccentSurface,
                  borderColor: palette.highContrast
                      ? palette.border
                      : supported
                      ? palette.successBorder
                      : palette.accentBorder,
                  borderWidth: palette.borderWidth,
                  textScale: scale,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              supported
                  ? latest.text
                  : 'Not matched in starter ISL vocabulary. No translation guessed.',
              style: TextStyle(
                fontSize: 15 * scale,
                height: 1.4,
                color: palette.textPrimary,
              ),
            ),
            if (supported) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: controller.speakLatestRecognized,
                    icon: const Icon(Icons.volume_up_rounded, size: 18),
                    label: const Text('Speak Aloud'),
                  ),
                  OutlinedButton.icon(
                    onPressed: controller.stopSpeaking,
                    icon: const Icon(Icons.stop_rounded, size: 18),
                    label: const Text('Stop Audio'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVocabularyCard({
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
            eyebrow: 'RECOGNIZED VOCABULARY',
            title: 'Supported Starter ISL Gestures',
            textScale: scale,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final gesture in controller.supportedGestures)
                EditorialPillBadge(
                  label: gesture,
                  backgroundColor: palette.background,
                  foregroundColor: palette.textPrimary,
                  borderColor: palette.border,
                  borderWidth: palette.borderWidth,
                  textScale: scale,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
