// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/feature_view_status.dart';
import '../models/isl_gesture_definition.dart';
import '../models/sign_avatar_playback_state.dart';
import '../models/sign_token.dart';
import '../providers/text_to_sign_controller.dart';
import '../services/isl_gesture_library.dart';
import '../theme/sign_editorial_theme.dart';
import 'communication_status_banner.dart';
import 'editorial_ui_primitives.dart';
import 'sign_avatar_view_contract.dart';

/// Full-screen vertical 3D ISL Animation Studio pairing a prominent top text
/// input card with a large, full-body realistic CC0 humanoid avatar stage and
/// live playback controls directly underneath.
class TextToSignPanel extends StatefulWidget {
  const TextToSignPanel({
    super.key,
    required this.controller,
    this.embedded = false,
    this.twoColumnStudio = false,
  });

  final TextToSignController controller;
  final bool embedded;

  /// When `true` (dedicated Text-to-Sign page), uses a spacious two-column
  /// desktop layout with input/drafts/translation on the left and the large
  /// realistic 3D avatar stage on the right.
  final bool twoColumnStudio;

  @override
  State<TextToSignPanel> createState() => _TextToSignPanelState();
}

class _TextToSignPanelState extends State<TextToSignPanel> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.controller.inputText);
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
        final resolutions = ctrl.tokenResolutions;
        final activeToken = ctrl.playbackState.activeToken;
        final activeResolution = activeToken == null
            ? null
            : resolutions.cast<SignTokenResolution?>().firstWhere(
                    (r) => r!.token == activeToken,
                    orElse: () => null,
                  ) ??
                  IslGestureLibrary.resolveToken(
                    activeToken,
                    isMockMode: ctrl.isMockMode,
                    usesFingerspellingFallback:
                        ctrl.usedFingerspellingFallback &&
                        !activeToken.isSupported,
                    isClipPackExcluded: ctrl.isClipPackUnavailable,
                  );
        final activeProvenance = activeResolution?.summaryStatus;

        final showTopBanner =
            ctrl.statusInfo.message != null &&
            ctrl.statusInfo.message!.isNotEmpty &&
            !(ctrl.isClipPackUnavailable &&
                ctrl.statusInfo.status == SignFeatureStatus.unavailable &&
                ctrl.avatarService.playbackState.value.status !=
                    SignAvatarPlaybackStatus.error);

        return LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 600;
            final useTwoColumn =
                widget.twoColumnStudio && constraints.maxWidth >= 980;
            final stageHeight = useTwoColumn
                ? 540.0
                : (constraints.maxWidth >= 640
                      ? 440.0
                      : constraints.maxWidth >= 360
                      ? 360.0
                      : 320.0);

            final inputSection = _buildInputSection(
              ctrl: ctrl,
              palette: palette,
              scale: scale,
              isMobile: isMobile,
              availableWidth: constraints.maxWidth,
            );
            final stageSection = SignAvatarViewContract(
              avatarService: ctrl.avatarService,
              reduceMotion: cfg.reduceMotion,
              highContrast: cfg.highContrast,
              sensoryFriendlyMode: cfg.sensoryFriendlyMode,
              textScale: scale,
              sourceText: ctrl.lastResult?.sourceText,
              fingerspellingActive: ctrl.usedFingerspellingFallback,
              canReplay: ctrl.canReplay,
              onReplay: ctrl.replayLast,
              onPlay: ctrl.playCurrentOrQueued,
              onUnsupportedToken: ctrl.recordUnsupportedToken,
              onRetry: ctrl.initialize,
              stageHeight: stageHeight,
              showFullControlBar: true,
              playbackSpeed: ctrl.playbackSpeed,
              onSpeedChanged: ctrl.setPlaybackSpeed,
              interSignPauseMs: ctrl.interSignPauseMs,
              onInterSignPauseChanged: ctrl.setInterSignPauseMs,
              cameraViewMode: ctrl.cameraViewMode,
              onCameraViewChanged: ctrl.setCameraViewMode,
              activeTokenStatus: activeProvenance,
              queueTokens: ctrl.playbackTokens,
              skippedPunctuation: ctrl.skippedPunctuation,
              pendingReviewDrafts: ctrl.activePendingDrafts,
            );
            final sequenceSection = _buildSequenceCardsSection(
              ctrl: ctrl,
              palette: palette,
              scale: scale,
            );
            final librarySection = _buildGestureLibrarySection(
              library: ctrl.gestureLibrary,
              palette: palette,
              scale: scale,
            );
            final recentSection = _buildRecentTranslationsSection(
              ctrl: ctrl,
              palette: palette,
              scale: scale,
            );

            final content = Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: useTwoColumn ? 1380 : 1220,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (showTopBanner) ...[
                      CommunicationStatusBanner(
                        stateInfo: ctrl.statusInfo,
                        highContrast: cfg.highContrast,
                        sensoryFriendlyMode: cfg.sensoryFriendlyMode,
                        textScale: scale,
                        onRetry: ctrl.initialize,
                      ),
                      SizedBox(height: palette.itemSpacing),
                    ],
                    if (useTwoColumn)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                inputSection,
                                SizedBox(height: palette.sectionSpacing),
                                sequenceSection,
                                if (!cfg.simplifiedLayout) ...[
                                  SizedBox(height: palette.itemSpacing + 6),
                                  librarySection,
                                  SizedBox(height: palette.itemSpacing + 6),
                                  recentSection,
                                ],
                              ],
                            ),
                          ),
                          SizedBox(width: palette.sectionSpacing),
                          Expanded(flex: 7, child: stageSection),
                        ],
                      )
                    else ...[
                      inputSection,
                      SizedBox(
                        height: isMobile ? 12 : palette.sectionSpacing,
                      ),
                      stageSection,
                      SizedBox(
                        height: isMobile ? 12 : palette.sectionSpacing,
                      ),
                      sequenceSection,
                      if (!cfg.simplifiedLayout) ...[
                        SizedBox(
                          height: isMobile ? 12 : palette.itemSpacing + 6,
                        ),
                        librarySection,
                        SizedBox(
                          height: isMobile ? 12 : palette.itemSpacing + 6,
                        ),
                        recentSection,
                      ],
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

  Widget _buildInputSection({
    required TextToSignController ctrl,
    required SignEditorialPalette palette,
    required double scale,
    required bool isMobile,
    required double availableWidth,
  }) {
    final isLoading = ctrl.statusInfo.status == SignFeatureStatus.loading;
    final stackButtons = availableWidth < 310 || scale > 1.35;
    final badge = EditorialPillBadge(
      label: ctrl.isMockMode
          ? 'Mock Vocabulary'
          : ctrl.isClipPackUnavailable
          ? 'Clips Pending License'
          : 'Bundled ISL',
      backgroundColor: palette.secondaryBackground,
      foregroundColor: palette.textPrimary,
      borderColor: palette.border,
      borderWidth: palette.borderWidth,
      textScale: scale,
    );

    final translateBtn = Semantics(
      button: true,
      label: 'Translate entered text to Indian Sign Language',
      child: FilledButton.icon(
        onPressed: isLoading
            ? null
            : () {
                FocusScope.of(context).unfocus();
                ctrl.convertAndPlay(_textController.text);
              },
        style: FilledButton.styleFrom(
          minimumSize: Size(
            isMobile ? 0 : 204,
            palette.minTouchTarget < 48 ? 48 : palette.minTouchTarget,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 14 : 22,
            vertical: isMobile ? 10 : 12,
          ),
        ),
        icon: const Icon(Icons.sign_language_rounded, size: 18),
        label: const Text(
          'Translate to Sign',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
    final clearBtn = Semantics(
      button: true,
      label: 'Clear entered text and sequence',
      child: OutlinedButton.icon(
        onPressed: () {
          _textController.clear();
          ctrl.clear();
        },
        style: OutlinedButton.styleFrom(
          minimumSize: Size(
            isMobile ? 88 : 100,
            palette.minTouchTarget < 48 ? 48 : palette.minTouchTarget,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 16,
            vertical: isMobile ? 10 : 12,
          ),
        ),
        icon: const Icon(Icons.clear_rounded, size: 18),
        label: const Text('Clear'),
      ),
    );

    return EditorialCard(
      palette: palette,
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.twoColumnStudio && isMobile)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Enter text to sign',
                  style: TextStyle(
                    fontSize: 15 * scale,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                badge,
              ],
            )
          else
            EditorialSectionHeader(
              palette: palette,
              eyebrow: 'SECTION 01 · TEXT INPUT & TRANSLATION',
              title: 'Text to Sign',
              subtitle: 'Convert your message into Indian Sign Language.',
              textScale: scale,
              trailing: badge,
            ),
          SizedBox(height: isMobile ? 10 : 12),
          Semantics(
            textField: true,
            label: 'Text to convert into Indian Sign Language',
            child: TextField(
              controller: _textController,
              minLines: isMobile ? 1 : 2,
              maxLines: isMobile ? 3 : 4,
              textInputAction: TextInputAction.done,
              style: TextStyle(
                fontSize: (isMobile ? 15 : 16.5) * scale,
                height: 1.4,
                color: palette.textPrimary,
              ),
              onChanged: ctrl.setInputText,
              onSubmitted: (value) {
                FocusScope.of(context).unfocus();
                ctrl.convertAndPlay(value);
              },
              decoration: InputDecoration(
                hintText: 'Type a word, sentence or message...',
                alignLabelWithHint: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 14 : 18,
                  vertical: isMobile ? 12 : 16,
                ),
              ),
            ),
          ),
          SizedBox(height: isMobile ? 10 : 14),
          if (isMobile && !stackButtons)
            Row(
              children: [
                Expanded(child: translateBtn),
                const SizedBox(width: 8),
                clearBtn,
              ],
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [translateBtn, clearBtn],
            ),
          const SizedBox(height: 8),
          Text(
            'Only validated vocabulary can be translated; word matching is not complete ISL grammar.',
            style: TextStyle(
              fontSize: (isMobile ? 11.5 : 12) * scale,
              height: 1.35,
              color: palette.textSecondary,
            ),
          ),
          if (ctrl.isFingerspellingAvailable) ...[
            const SizedBox(height: 8),
            Divider(color: palette.border, height: 1, thickness: 1),
            Material(
              type: MaterialType.transparency,
              child: SwitchListTile.adaptive(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Fingerspell unsupported words (A–Z fallback)',
                  style: TextStyle(
                    fontSize: 13 * scale,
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
            eyebrow: 'SIGN BREAKDOWN',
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
                    'Type a word, sentence or message above and tap Translate to Sign to display each sign token and drive the 3D avatar.',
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
                resolution: ctrl.tokenResolutions.length > i
                    ? ctrl.tokenResolutions[i]
                    : IslGestureLibrary.resolveToken(
                        result.tokens[i],
                        isMockMode: ctrl.isMockMode,
                        usesFingerspellingFallback:
                            ctrl.usedFingerspellingFallback &&
                            !result.tokens[i].isSupported,
                        isClipPackExcluded: ctrl.isClipPackUnavailable,
                      ),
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
                  ctrl.hasActivePendingDraft
                      ? 'Not yet production-validated: ${ctrl.activePendingDrafts.map((d) => '${d.gloss} (${d.reviewBannerLabel} · ${d.sourceName})').join('; ')}.'
                      : ctrl.usedFingerspellingFallback
                      ? 'Unsupported word(s) shown via A–Z fingerspelling fallback '
                            '(letter spelling only, not a grammatical ISL sentence): '
                            '${result.unsupportedWords.join(', ')}'
                      : 'Unsupported vocabulary (no verified animation clip bundled): '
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

  Widget _buildGestureLibrarySection({
    required IslGestureLibrary library,
    required SignEditorialPalette palette,
    required double scale,
  }) {
    final summaries = library.categorySummaries;

    return EditorialCard(
      palette: palette,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Material(
        type: MaterialType.transparency,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            childrenPadding: const EdgeInsets.fromLTRB(4, 4, 4, 14),
            title: Text(
              'GESTURE LIBRARY',
              style: SignEditorialTheme.eyebrowStyle(palette, scale),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Expandable ISL Catalog · ${IslGestureCategory.values.length} Categories',
                    style: TextStyle(
                      fontSize: 15.5 * scale,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  EditorialPillBadge(
                    label: '${library.verifiedCount} Verified ISL',
                    backgroundColor: palette.secondaryBackground,
                    foregroundColor: palette.textPrimary,
                    borderColor: palette.border,
                    borderWidth: palette.borderWidth,
                    textScale: scale,
                  ),
                  if (library.pendingReviewCount > 0)
                    EditorialPillBadge(
                      label: '${library.pendingReviewCount} Pending Review',
                      backgroundColor: palette.accentSurface,
                      foregroundColor: palette.onAccentSurface,
                      borderColor: palette.accentBorder,
                      borderWidth: palette.borderWidth,
                      textScale: scale,
                    ),
                  EditorialPillBadge(
                    label: '${library.demoCount} Demo Pose',
                    backgroundColor: palette.secondaryBackground,
                    foregroundColor: palette.textPrimary,
                    borderColor: palette.border,
                    borderWidth: palette.borderWidth,
                    textScale: scale,
                  ),
                ],
              ),
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Each gesture slot defines ID, gloss, animation asset reference, '
                  'bone/hand mapping, duration, start/end pose, transition, license, '
                  'attribution, and validation status. Only genuinely bundled or '
                  'procedural demo animations are marked playable.',
                  style: TextStyle(
                    fontSize: 12.5 * scale,
                    height: 1.4,
                    color: palette.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < summaries.length; i++) ...[
                _CategorySummaryRow(
                  summary: summaries[i],
                  palette: palette,
                  textScale: scale,
                ),
                if (i != summaries.length - 1) const SizedBox(height: 8),
              ],
            ],
          ),
        ),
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
}

class _CategorySummaryRow extends StatelessWidget {
  const _CategorySummaryRow({
    required this.summary,
    required this.palette,
    required this.textScale,
  });

  final IslCategorySummary summary;
  final SignEditorialPalette palette;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final statusText = summary.playableCount == 0
        ? 'Planned (${summary.unsupportedCount} slot(s) awaiting licensed clip)'
        : '${summary.verifiedCount} verified · '
              '${summary.pendingReviewCount > 0 ? '${summary.pendingReviewCount} pending review · ' : ''}'
              '${summary.demoCount} demo · '
              '${summary.fingerspellingCount} letters · ${summary.unsupportedCount} planned';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(SignEditorialPalette.radiusInput),
        border: Border.all(color: palette.border, width: palette.borderWidth),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.category.label,
                  style: TextStyle(
                    fontSize: 13.5 * textScale,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  summary.category.description,
                  style: TextStyle(
                    fontSize: 12 * textScale,
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 11.5 * textScale,
                    fontWeight: FontWeight.w600,
                    color: summary.playableCount > 0
                        ? (palette.highContrast
                              ? palette.textPrimary
                              : palette.successAccent)
                        : palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SignTokenStructuredCard extends StatelessWidget {
  const _SignTokenStructuredCard({
    required this.index,
    required this.token,
    required this.resolution,
    required this.isActive,
    required this.isMockMode,
    required this.usesFingerspelling,
    required this.palette,
    required this.textScale,
  });

  final int index;
  final SignToken token;
  final SignTokenResolution resolution;
  final bool isActive;
  final bool isMockMode;
  final bool usesFingerspelling;
  final SignEditorialPalette palette;
  final double textScale;

  @override
  Widget build(BuildContext context) {
    final stepNumber = (index + 1).toString().padLeft(2, '0');
    final cardBg = isActive ? palette.secondaryBackground : palette.background;
    final borderColor = isActive
        ? (palette.highContrast ? palette.border : palette.accent)
        : (palette.highContrast || resolution.isVerifiedPlayableIsl
              ? palette.border
              : palette.accentBorder);
    final durationSeconds = (token.durationMs / 1000).toStringAsFixed(1);
    final classification = resolution.summaryStatus;

    final isPendingDraft =
        classification == IslGestureValidationStatus.pendingReviewDraft;
    final statusLabel = isActive
        ? (token.isSupported
              ? 'Playing Now'
              : isPendingDraft
              ? 'Previewing Draft'
              : 'Text Fallback')
        : classification.label;

    final statusBg = palette.highContrast
        ? palette.cardBackground
        : isActive
        ? palette.buttonPrimary
        : classification == IslGestureValidationStatus.verifiedIsl
        ? palette.successSurface
        : classification == IslGestureValidationStatus.demoTestOnly
        ? palette.secondaryBackground
        : palette.accentSurface;
    final statusFg = palette.highContrast
        ? palette.textPrimary
        : isActive
        ? palette.onButtonPrimary
        : classification == IslGestureValidationStatus.verifiedIsl
        ? palette.onSuccessSurface
        : classification == IslGestureValidationStatus.demoTestOnly
        ? palette.textPrimary
        : palette.onAccentSurface;
    final statusBorder = palette.highContrast
        ? palette.border
        : isActive
        ? palette.buttonPrimary
        : classification == IslGestureValidationStatus.verifiedIsl
        ? palette.successBorder
        : classification == IslGestureValidationStatus.demoTestOnly
        ? palette.border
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
                            : isPendingDraft
                            ? '${token.gloss} (Pending Review Draft)'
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
                  const SizedBox(height: 4),
                  Text(
                    'Mapping: ${resolution.mappingStatus.label} · '
                    'Animation: ${resolution.animationStatus.label} · '
                    'Validation: ${resolution.validationStatus.label}',
                    style: TextStyle(
                      fontSize: 11.5 * textScale,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${resolution.explanation} (${durationSeconds}s)',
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
