import 'dart:async';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/feature_view_status.dart';
import '../models/sign_avatar_playback_state.dart';
import '../models/sign_token.dart';
import '../providers/text_to_sign_controller.dart';
import '../services/keyframed_sign_avatar_service.dart';
import '../theme/sign_editorial_theme.dart';
import 'communication_status_banner.dart';
import 'editorial_ui_primitives.dart';
import 'sign_avatar_view_contract.dart';

/// Text-to-ISL translation dashboard pairing the prominent 3D sign avatar
/// stage with structured input, word-by-sign cards, and session history.
class TextToSignPanel extends StatefulWidget {
  const TextToSignPanel({super.key, required this.controller});

  final TextToSignController controller;

  @override
  State<TextToSignPanel> createState() => _TextToSignPanelState();
}

class _TextToSignPanelState extends State<TextToSignPanel> {
  static const List<String> _samplePhrases = [
    'Namaste',
    'Thank you help',
    'Water please',
    'Doctor pain',
    'Hello appointment',
  ];

  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.controller.inputText);
    final service = widget.controller.avatarService;
    if (service is KeyframedSignAvatarService &&
        !service.isRendererReady &&
        service.playbackState.value.status == SignAvatarPlaybackStatus.idle) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || service.isRendererReady) {
          return;
        }
        unawaited(widget.controller.initialize());
      });
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _triggerPhrase(String phrase) {
    _textController.value = TextEditingValue(
      text: phrase,
      selection: TextSelection.collapsed(offset: phrase.length),
    );
    widget.controller.convertAndPlay(phrase);
  }

  int? _resolveActiveWordIndex(
    TextToSignController ctrl,
    SignSequenceResult result,
  ) {
    final playback = ctrl.playbackState;
    final activeIdx = playback.activeIndex;
    if (activeIdx < 0 ||
        (playback.status != SignAvatarPlaybackStatus.playing &&
            playback.status != SignAvatarPlaybackStatus.paused &&
            playback.status != SignAvatarPlaybackStatus.unsupportedFallback)) {
      return null;
    }
    if (!ctrl.usedFingerspellingFallback) {
      return activeIdx < result.tokens.length ? activeIdx : null;
    }

    var cursor = 0;
    for (var i = 0; i < result.tokens.length; i++) {
      final token = result.tokens[i];
      if (token.isSupported) {
        if (activeIdx == cursor) {
          return i;
        }
        cursor += 1;
      } else {
        final letterCount = token.gloss.replaceAll(RegExp(r'[^A-Za-z]'), '');
        final span = letterCount.isEmpty ? 1 : letterCount.length;
        if (activeIdx >= cursor && activeIdx < cursor + span) {
          return i;
        }
        cursor += span;
      }
    }
    return null;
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

        final avatarSection = SignAvatarViewContract(
          avatarService: ctrl.avatarService,
          reduceMotion: cfg.reduceMotion,
          highContrast: cfg.highContrast,
          sensoryFriendlyMode: cfg.sensoryFriendlyMode,
          textScale: scale,
          sourceText: ctrl.lastResult?.sourceText,
          fingerspellingActive: ctrl.usedFingerspellingFallback,
          canReplay: ctrl.canReplay,
          onReplay: ctrl.replayLast,
          onUnsupportedToken: ctrl.recordUnsupportedToken,
          onRetry: ctrl.initialize,
        );

        final briefSection = cfg.simplifiedLayout
            ? null
            : _buildSequenceBrief(ctrl: ctrl, palette: palette, scale: scale);

        final composerSection = _buildComposerSection(
          ctrl: ctrl,
          palette: palette,
          scale: scale,
        );

        final sequenceSection = _buildSequenceCardsSection(
          ctrl: ctrl,
          palette: palette,
          scale: scale,
        );

        final recentSection = cfg.simplifiedLayout
            ? null
            : _buildRecentTranslationsSection(
                ctrl: ctrl,
                palette: palette,
                scale: scale,
              );

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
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
                        onRetry: ctrl.initialize,
                      ),
                      if (ctrl.statusInfo.message != null &&
                          ctrl.statusInfo.message!.isNotEmpty)
                        SizedBox(height: palette.itemSpacing),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  avatarSection,
                                  if (briefSection != null) ...[
                                    SizedBox(height: palette.itemSpacing + 4),
                                    briefSection,
                                  ],
                                ],
                              ),
                            ),
                            SizedBox(width: palette.sectionSpacing),
                            Expanded(
                              flex: 5,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  composerSection,
                                  SizedBox(height: palette.itemSpacing + 4),
                                  sequenceSection,
                                  if (recentSection != null) ...[
                                    SizedBox(height: palette.itemSpacing + 4),
                                    recentSection,
                                  ],
                                ],
                              ),
                            ),
                          ],
                        )
                      else ...[
                        composerSection,
                        SizedBox(height: palette.itemSpacing + 4),
                        avatarSection,
                        SizedBox(height: palette.itemSpacing + 4),
                        sequenceSection,
                        if (recentSection != null) ...[
                          SizedBox(height: palette.itemSpacing + 4),
                          recentSection,
                        ],
                        if (briefSection != null) ...[
                          SizedBox(height: palette.itemSpacing + 4),
                          briefSection,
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

  Widget _buildComposerSection({
    required TextToSignController ctrl,
    required SignEditorialPalette palette,
    required double scale,
  }) {
    final isLoading = ctrl.statusInfo.status == SignFeatureStatus.loading;

    return EditorialCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EditorialSectionHeader(
            palette: palette,
            eyebrow: 'STEP 01 · TRANSLATION INPUT',
            title: 'Text-to-ISL Sign Demo',
            textScale: scale,
            subtitle:
                'Match starter English words to simulated or bundled ISL gloss tokens. Not a complete or fluent ISL sentence translator.',
          ),
          SizedBox(height: palette.itemSpacing + 4),
          TextField(
            controller: _textController,
            minLines: 2,
            maxLines: 4,
            textInputAction: TextInputAction.done,
            style: TextStyle(
              fontSize: 15.5 * scale,
              height: 1.4,
              color: palette.textPrimary,
            ),
            onChanged: ctrl.setInputText,
            onSubmitted: (value) => ctrl.convertAndPlay(value),
            decoration: const InputDecoration(
              labelText: 'English phrase for ISL avatar',
              hintText: 'Try: Namaste, thank you, water please',
              alignLabelWithHint: true,
            ),
          ),
          SizedBox(height: palette.itemSpacing + 4),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: isLoading
                    ? null
                    : () => ctrl.convertAndPlay(_textController.text),
                style: FilledButton.styleFrom(
                  minimumSize: Size(192, palette.minTouchTarget + 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                ),
                icon: const Icon(Icons.sign_language_rounded, size: 19),
                label: const Text('Translate to Sign'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  _textController.clear();
                  ctrl.clear();
                },
                icon: const Icon(Icons.clear_rounded, size: 18),
                label: const Text('Clear'),
              ),
            ],
          ),
          SizedBox(height: palette.itemSpacing + 6),
          Text(
            'STARTER ISL SAMPLE PHRASES',
            style: SignEditorialTheme.eyebrowStyle(palette, scale),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final phrase in _samplePhrases)
                ActionChip(
                  label: Text(phrase),
                  onPressed: () => _triggerPhrase(phrase),
                ),
            ],
          ),
          SizedBox(height: palette.itemSpacing + 4),
          Divider(color: palette.border, height: 1, thickness: 1),
          const SizedBox(height: 6),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Fingerspell unsupported words (A–Z fallback)',
                style: TextStyle(
                  fontSize: 13.5 * scale,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
              subtitle: Text(
                'Spells unsupported words letter-by-letter; not an ISL word or grammar translation.',
                style: TextStyle(
                  fontSize: 11.5 * scale,
                  color: palette.textSecondary,
                ),
              ),
              value: ctrl.allowFingerspellingFallback,
              onChanged: ctrl.setAllowFingerspellingFallback,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSequenceCardsSection({
    required TextToSignController ctrl,
    required SignEditorialPalette palette,
    required double scale,
  }) {
    final result = ctrl.lastResult;
    final activeWordIndex = result == null
        ? null
        : _resolveActiveWordIndex(ctrl, result);

    return EditorialCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EditorialSectionHeader(
            palette: palette,
            eyebrow: 'STEP 02 · SIGN BREAKDOWN',
            title: 'ISL Gloss Sequence',
            textScale: scale,
            trailing: result != null && result.tokens.isNotEmpty
                ? EditorialPillBadge(
                    label: '${result.tokens.length} Signs',
                    backgroundColor: palette.secondaryBackground,
                    foregroundColor: palette.textPrimary,
                    borderColor: palette.border,
                    borderWidth: palette.borderWidth,
                    textScale: scale,
                  )
                : null,
          ),
          SizedBox(height: palette.itemSpacing + 2),
          if (ctrl.statusInfo.status == SignFeatureStatus.loading)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: BorderRadius.circular(
                  SignEditorialPalette.radiusInput,
                ),
                border: Border.all(
                  color: palette.border,
                  width: palette.borderWidth,
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: palette.buttonPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Loading ISL vocabulary and 3D avatar assets...',
                      style: SignEditorialTheme.bodyMutedStyle(palette, scale),
                    ),
                  ),
                ],
              ),
            )
          else if (result == null || result.tokens.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: BorderRadius.circular(
                  SignEditorialPalette.radiusInput,
                ),
                border: Border.all(
                  color: palette.border,
                  width: palette.borderWidth,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.translate_rounded,
                    size: 22,
                    color: palette.textSecondary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No Active Translation Yet',
                    style: TextStyle(
                      fontSize: 14.5 * scale,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Enter an English sentence above or tap a starter phrase to display structured ISL sign cards and animate the 3D avatar.',
                    style: SignEditorialTheme.bodyMutedStyle(
                      palette,
                      scale,
                      size: 13,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Semantics(
              label: 'Entered sentence: ${result.sourceText}',
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.background,
                  borderRadius: BorderRadius.circular(
                    SignEditorialPalette.radiusInput,
                  ),
                  border: Border.all(
                    color: palette.border,
                    width: palette.borderWidth,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ENTERED SENTENCE',
                      style: SignEditorialTheme.eyebrowStyle(palette, scale),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      result.sourceText,
                      style: TextStyle(
                        fontSize: 15.5 * scale,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < result.tokens.length; i++) ...[
              _SignTokenStructuredCard(
                index: i,
                token: result.tokens[i],
                isActive: activeWordIndex == i,
                isMockMode: ctrl.isMockMode,
                usesFingerspelling:
                    ctrl.usedFingerspellingFallback &&
                    !result.tokens[i].isSupported,
                palette: palette,
                textScale: scale,
              ),
              if (i != result.tokens.length - 1) const SizedBox(height: 8),
            ],
            if (result.hasUnsupportedWords) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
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
                  ctrl.usedFingerspellingFallback
                      ? 'Unsupported word(s) shown via A–Z fingerspelling fallback '
                            '(letter spelling only, not a grammatical ISL sentence): '
                            '${result.unsupportedWords.join(', ')}'
                      : 'Unsupported words (text fallback only): '
                            '${result.unsupportedWords.join(', ')}',
                  style: TextStyle(
                    fontSize: 12.5 * scale,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    color: palette.highContrast
                        ? palette.textPrimary
                        : palette.onAccentSurface,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildRecentTranslationsSection({
    required TextToSignController ctrl,
    required SignEditorialPalette palette,
    required double scale,
  }) {
    final recents = ctrl.recentSequences;

    return EditorialCard(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EditorialSectionHeader(
            palette: palette,
            eyebrow: 'EPHEMERAL SESSION HISTORY',
            title: 'Recent Translations',
            textScale: scale,
            trailing: recents.isNotEmpty
                ? TextButton(
                    onPressed: ctrl.clearRecentSequences,
                    child: const Text('Clear History'),
                  )
                : EditorialPillBadge(
                    label: 'Not Saved',
                    backgroundColor: palette.secondaryBackground,
                    foregroundColor: palette.textPrimary,
                    borderColor: palette.border,
                    borderWidth: palette.borderWidth,
                    textScale: scale,
                  ),
          ),
          const SizedBox(height: 10),
          if (recents.isEmpty)
            Text(
              'Sentences translated during this session appear here for quick replay and are never saved.',
              style: SignEditorialTheme.bodyMutedStyle(
                palette,
                scale,
                size: 13,
              ),
            )
          else
            for (var i = 0; i < recents.length; i++) ...[
              _RecentTranslationTile(
                sequence: recents[i],
                palette: palette,
                textScale: scale,
                onTap: () => _triggerPhrase(recents[i].sourceText),
              ),
              if (i != recents.length - 1) const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }

  Widget _buildSequenceBrief({
    required TextToSignController ctrl,
    required SignEditorialPalette palette,
    required double scale,
  }) {
    final result = ctrl.lastResult;
    final playback = ctrl.playbackState;
    final totalTokens = result?.tokens.length ?? 0;
    final unsupportedCount = result?.unsupportedWords.length ?? 0;
    final supportedCount = totalTokens - unsupportedCount;
    final progressPct = playback.totalTokens > 0
        ? '${(playback.progress.clamp(0.0, 1.0) * 100).round()}%'
        : '—';

    return EditorialDarkBriefCard(
      palette: palette,
      eyebrow: 'SIGN SEQUENCE BRIEF',
      title: result == null
          ? 'Indian Sign Language (ISL)'
          : '$totalTokens Gloss Signs Queued',
      textScale: scale,
      metrics: [
        (
          label: ctrl.isMockMode
              ? 'Starter Vocabulary (Mock)'
              : 'Bundled Vocabulary',
          value: '${ctrl.supportedVocabulary.length} words',
        ),
        (
          label: 'Matched Word Signs',
          value: result == null ? '—' : '$supportedCount',
        ),
        (
          label: 'Text / Letter Fallback',
          value: result == null ? '—' : '$unsupportedCount',
        ),
        (label: 'Animation Progress', value: progressPct),
      ],
      tags: [
        ctrl.isMockMode
            ? 'Mock Demo · Not Fluent ISL'
            : ctrl.isClipPackUnavailable
            ? 'Clips Excluded Pending License'
            : 'ISL Standard (Review Pending)',
        ctrl.allowFingerspellingFallback
            ? 'A–Z Fallback Enabled'
            : 'Explicit Text Fallback',
      ],
    );
  }
}

class _SignTokenStructuredCard extends StatelessWidget {
  const _SignTokenStructuredCard({
    required this.index,
    required this.token,
    required this.isActive,
    required this.isMockMode,
    required this.usesFingerspelling,
    required this.palette,
    required this.textScale,
  });

  final int index;
  final SignToken token;
  final bool isActive;
  final bool isMockMode;
  final bool usesFingerspelling;
  final SignEditorialPalette palette;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final stepNumber = (index + 1).toString().padLeft(2, '0');
    final cardBg = isActive
        ? (palette.highContrast
              ? palette.secondaryBackground
              : palette.secondaryBackground)
        : palette.background;
    final borderColor = isActive
        ? (palette.highContrast ? palette.border : palette.accent)
        : (palette.highContrast || token.isSupported
              ? palette.border
              : palette.accentBorder);
    final durationSeconds = (token.durationMs / 1000).toStringAsFixed(1);

    final statusLabel = isActive
        ? 'Playing Now'
        : token.isSupported
        ? (isMockMode ? 'Mock Match' : 'Vocab Match')
        : usesFingerspelling
        ? 'A–Z Fingerspell'
        : 'Fallback';

    final statusBg = palette.highContrast
        ? palette.cardBackground
        : isActive
        ? palette.buttonPrimary
        : token.isSupported
        ? palette.successSurface
        : palette.accentSurface;
    final statusFg = palette.highContrast
        ? palette.textPrimary
        : isActive
        ? palette.onButtonPrimary
        : token.isSupported
        ? palette.onSuccessSurface
        : palette.onAccentSurface;
    final statusBorder = palette.highContrast
        ? palette.border
        : isActive
        ? palette.buttonPrimary
        : token.isSupported
        ? palette.successBorder
        : palette.accentBorder;

    return Semantics(
      container: true,
      selected: isActive,
      label:
          'Sign $stepNumber: ${token.gloss}. Status: $statusLabel. Duration $durationSeconds seconds.',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
          border: Border.all(
            color: borderColor,
            width: isActive ? 1.8 : palette.borderWidth,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isActive
                    ? palette.buttonPrimary
                    : palette.cardBackground,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isActive ? palette.buttonPrimary : palette.border,
                  width: palette.borderWidth,
                ),
              ),
              child: Text(
                stepNumber,
                style: TextStyle(
                  fontSize: 11 * textScale,
                  fontWeight: FontWeight.w700,
                  fontFeatures: SignEditorialTheme.tabularFigures,
                  color: isActive
                      ? palette.onButtonPrimary
                      : palette.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        token.isSupported
                            ? token.gloss
                            : '${token.gloss} (Fallback)',
                        style: TextStyle(
                          fontSize: 14 * textScale,
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      EditorialPillBadge(
                        label: statusLabel,
                        backgroundColor: statusBg,
                        foregroundColor: statusFg,
                        borderColor: statusBorder,
                        borderWidth: palette.borderWidth,
                        textScale: textScale,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    token.isSupported
                        ? (isMockMode
                              ? 'Simulated starter sign · ${durationSeconds}s (demo only)'
                              : 'Bundled clip metadata · ${durationSeconds}s (ISL review pending)')
                        : usesFingerspelling
                        ? 'A–Z letter spelling fallback · not a word translation'
                        : 'No bundled sign clip · ${durationSeconds}s text fallback',
                    style: TextStyle(
                      fontSize: 11.5 * textScale,
                      color: palette.textSecondary,
                      fontFeatures: SignEditorialTheme.tabularFigures,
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

class _RecentTranslationTile extends StatelessWidget {
  const _RecentTranslationTile({
    required this.sequence,
    required this.palette,
    required this.textScale,
    required this.onTap,
  });

  final SignSequenceResult sequence;
  final SignEditorialPalette palette;
  final double textScale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fallbackCount = sequence.unsupportedWords.length;
    final summary = fallbackCount == 0
        ? '${sequence.tokens.length} sign(s) · All matched'
        : '${sequence.tokens.length} sign(s) · $fallbackCount fallback';

    return Semantics(
      button: true,
      label: 'Replay recent translation ${sequence.sourceText}',
      child: Material(
        color: palette.background,
        borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
        child: InkWell(
          onTap: onTap,
          hoverColor: palette.secondaryBackground,
          borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
          child: Container(
            constraints: BoxConstraints(minHeight: palette.minTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(
                SignEditorialPalette.radiusInput,
              ),
              border: Border.all(
                color: palette.border,
                width: palette.borderWidth,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '"${sequence.sourceText}"',
                        style: TextStyle(
                          fontSize: 13.5 * textScale,
                          fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        summary,
                        style: TextStyle(
                          fontSize: 11.5 * textScale,
                          color: palette.textSecondary,
                          fontFeatures: SignEditorialTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.replay_rounded,
                  size: 18,
                  color: palette.buttonPrimary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
