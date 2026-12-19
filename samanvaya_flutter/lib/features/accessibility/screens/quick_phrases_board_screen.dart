// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../core/services/app_shell_contract.dart';
import '../../../core/services/quick_phrase_service.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/accessibility_feature_state.dart';
import '../providers/quick_phrases_controller.dart';
import '../services/aac_speech_service.dart';
import '../widgets/quick_phrase_editor_sheet.dart';
import '../widgets/quick_phrase_tile.dart';

/// AAC Quick Phrases Board screen (`/accessibility/aac`).
///
/// Consumes Member 1's shared [QuickPhraseService] (integer IDs) and delegates
/// speech playback through [CoordinatorAacSpeechService] (shared
/// [SpeechCoordinator]) so explicit speech always works independently of
/// `audioAlertsEnabled`.
class QuickPhrasesBoardScreen extends StatefulWidget {
  const QuickPhrasesBoardScreen({super.key, this.controller});

  /// Optional externally owned controller (primarily for tests).
  final QuickPhrasesController? controller;

  @override
  State<QuickPhrasesBoardScreen> createState() =>
      _QuickPhrasesBoardScreenState();
}

class _QuickPhrasesBoardScreenState extends State<QuickPhrasesBoardScreen> {
  AacSpeechService? _ownedSpeechService;
  QuickPhrasesController? _ownedController;
  bool _initialized = false;

  QuickPhrasesController get _controller =>
      widget.controller ?? _ownedController!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) {
      return;
    }
    _initialized = true;

    if (widget.controller == null) {
      final deps = AppDependenciesScope.of(context);
      _ownedSpeechService = CoordinatorAacSpeechService(
        coordinator: deps.speechCoordinator,
      );
      _ownedController = QuickPhrasesController(
        quickPhraseService: deps.quickPhraseService,
        preferencesService: deps.preferencesService,
        speechService: _ownedSpeechService!,
      );
    }
    _controller.load();
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    _ownedSpeechService?.dispose();
    super.dispose();
  }

  Future<void> _openAddSheet() async {
    final form = await QuickPhraseEditorSheet.show(
      context,
      initialCategory: _controller.selectedCategory ?? 'general',
    );
    if (form == null || !mounted) {
      return;
    }

    final nextOrder = _controller.phrases.isEmpty
        ? 0
        : _controller.phrases
                  .map((p) => p.sortOrder)
                  .reduce((a, b) => a > b ? a : b) +
              1;

    final ok = await _controller.addPhrase(
      QuickPhraseDraft(
        label: form.label,
        phraseText: form.phraseText,
        category: form.category,
        locale: _controller.effectiveVoiceLocale,
        sortOrder: nextOrder,
        isFavorite: form.isFavorite,
      ),
    );
    if (!mounted) {
      return;
    }
    _showMessage(
      ok
          ? 'Added "${form.label}".'
          : (_controller.state.errorMessage ?? 'Could not add phrase.'),
    );
  }

  Future<void> _openEditSheet(QuickPhraseItem item) async {
    final form = await QuickPhraseEditorSheet.show(
      context,
      initialLabel: item.label,
      initialPhraseText: item.phraseText,
      initialCategory: item.category,
      initialIsFavorite: item.isFavorite,
      isEditing: true,
    );
    if (form == null || !mounted) {
      return;
    }

    final ok = await _controller.updatePhrase(
      item.id,
      QuickPhraseDraft(
        label: form.label,
        phraseText: form.phraseText,
        category: form.category,
        locale: item.locale,
        sortOrder: item.sortOrder,
        isFavorite: form.isFavorite,
      ),
    );
    if (!mounted) {
      return;
    }
    _showMessage(
      ok
          ? 'Updated "${form.label}".'
          : (_controller.state.errorMessage ?? 'Could not update phrase.'),
    );
  }

  Future<void> _confirmDelete(QuickPhraseItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete quick phrase?'),
        content: Text('Remove "${item.label}" from your AAC board?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_delete_phrase_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    final ok = await _controller.deletePhrase(item.id);
    if (!mounted) {
      return;
    }
    _showMessage(
      ok
          ? 'Deleted "${item.label}".'
          : (_controller.state.errorMessage ?? 'Could not delete phrase.'),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Phrases'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh quick phrases',
            onPressed: () =>
                _controller.load(category: _controller.selectedCategory),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (_controller.state.isLoading) {
            return const SizedBox.shrink();
          }
          return FloatingActionButton.extended(
            key: const Key('add_quick_phrase_fab'),
            onPressed: _controller.state.isSubmitting ? null : _openAddSheet,
            icon: const Icon(Icons.add),
            label: const Text('Add phrase'),
          );
        },
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final state = _controller.state;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 760;
                final maxWidth = isWide ? 960.0 : 580.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    a11y.pagePadding,
                    a11y.pagePadding,
                    a11y.pagePadding,
                    a11y.pagePadding + 88,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildSpeechBanner(a11y, colors, textTheme),
                          SizedBox(height: a11y.itemSpacing),
                          _buildCategoryFilter(a11y),
                          SizedBox(height: a11y.sectionSpacing),
                          _buildContent(
                            state: state,
                            isWide: isWide,
                            a11y: a11y,
                            colors: colors,
                            textTheme: textTheme,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildSpeechBanner(
    AccessibilityThemeExtension a11y,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    final isSpeaking = _controller.speechStatus == AacSpeechStatus.speaking;
    final notice = _controller.speechNotice;
    final lastLabel = _controller.lastSpokenLabel;

    final String heading;
    final IconData icon;
    if (isSpeaking) {
      heading = 'Speaking "${lastLabel ?? 'phrase'}"…';
      icon = Icons.graphic_eq;
    } else if (_controller.speechStatus == AacSpeechStatus.unavailable) {
      heading = 'Speech unavailable on this device';
      icon = Icons.volume_off_outlined;
    } else if (_controller.speechStatus == AacSpeechStatus.error) {
      heading = 'Speech playback error';
      icon = Icons.error_outline;
    } else if (lastLabel != null) {
      heading = 'Last spoken: "$lastLabel"';
      icon = Icons.record_voice_over_outlined;
    } else {
      heading = 'Tap any phrase to speak it aloud';
      icon = Icons.record_voice_over_outlined;
    }

    return Semantics(
      liveRegion: true,
      child: SamanvayaHeroPanel(
        eyebrow: 'AAC SPEECH OUTPUT',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: a11y.onHeroSurface.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: a11y.onHeroSurface.withValues(alpha: 0.22),
                        width: a11y.borderWidth,
                      ),
                    ),
                    child: Icon(icon, color: a11y.onHeroSurface, size: 22),
                  ),
                ),
                SizedBox(width: a11y.itemSpacing),
                Expanded(
                  child: Text(
                    heading,
                    style: textTheme.titleMedium?.copyWith(
                      color: a11y.onHeroSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              notice ??
                  'Voice locale: ${_controller.effectiveVoiceLocale}. '
                      'Explicit AAC speech works even when audio alerts are muted.',
              style: textTheme.bodySmall?.copyWith(
                color: notice != null ? a11y.onHeroSurface : a11y.onHeroMuted,
              ),
            ),
            if (isSpeaking) ...<Widget>[
              SizedBox(height: a11y.itemSpacing),
              OutlinedButton.icon(
                key: const Key('aac_stop_speech_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: a11y.onHeroSurface,
                  side: BorderSide(
                    color: a11y.onHeroSurface.withValues(alpha: 0.6),
                    width: a11y.borderWidth,
                  ),
                ),
                onPressed: _controller.stopSpeech,
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('Stop speech'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilter(AccessibilityThemeExtension a11y) {
    final selected = _controller.selectedCategory;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SamanvayaEyebrow('FILTER BY CATEGORY'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            ChoiceChip(
              label: const Text('All'),
              selected: selected == null,
              onSelected: (_) => _controller.selectCategory(null),
            ),
            for (final category in _controller.availableCategories)
              ChoiceChip(
                label: Text(category),
                selected: selected == category,
                onSelected: (_) => _controller.selectCategory(category),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildContent({
    required AccessibilityFeatureState<List<QuickPhraseItem>> state,
    required bool isWide,
    required AccessibilityThemeExtension a11y,
    required ColorScheme colors,
    required TextTheme textTheme,
  }) {
    if (state.isLoading && !state.hasData) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(a11y.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Loading quick phrases…', style: textTheme.titleMedium),
              if (!a11y.reduceMotion) ...<Widget>[
                SizedBox(height: a11y.itemSpacing),
                const LinearProgressIndicator(),
              ],
            ],
          ),
        ),
      );
    }

    final items = state.data ?? const <QuickPhraseItem>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (state.isError && state.errorMessage != null) ...<Widget>[
          Card(
            color: colors.errorContainer,
            child: Padding(
              padding: EdgeInsets.all(a11y.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    state.errorMessage!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onErrorContainer,
                    ),
                  ),
                  SizedBox(height: a11y.itemSpacing),
                  OutlinedButton.icon(
                    onPressed: () => _controller.load(
                      category: _controller.selectedCategory,
                    ),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: a11y.sectionSpacing),
        ],
        if (items.isEmpty)
          Card(
            child: Padding(
              padding: EdgeInsets.all(a11y.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _controller.selectedCategory == null
                        ? 'No quick phrases saved yet'
                        : 'No phrases in "${_controller.selectedCategory}"',
                    style: textTheme.titleMedium,
                  ),
                  SizedBox(height: a11y.itemSpacing / 2),
                  Text(
                    'Add a short communication phrase to speak or display it quickly.',
                    style: textTheme.bodyMedium,
                  ),
                  SizedBox(height: a11y.itemSpacing),
                  FilledButton.icon(
                    onPressed: _openAddSheet,
                    icon: const Icon(Icons.add),
                    label: const Text('Add first phrase'),
                  ),
                ],
              ),
            ),
          )
        else if (isWide)
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - a11y.itemSpacing) / 2;
              return Wrap(
                spacing: a11y.itemSpacing,
                runSpacing: a11y.itemSpacing,
                children: items
                    .map(
                      (item) => SizedBox(
                        width: tileWidth,
                        child: _buildPhraseCard(item),
                      ),
                    )
                    .toList(growable: false),
              );
            },
          )
        else
          for (var i = 0; i < items.length; i++) ...<Widget>[
            _buildPhraseCard(items[i]),
            if (i < items.length - 1) SizedBox(height: a11y.itemSpacing),
          ],
      ],
    );
  }

  Widget _buildPhraseCard(QuickPhraseItem item) {
    final isSpeaking = _controller.speakingPhraseId == item.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        QuickPhraseTile(
          key: ValueKey<int>(item.id),
          label: item.label,
          phraseText: item.phraseText,
          category: item.category,
          isFavorite: item.isFavorite,
          isSelected: isSpeaking,
          onTap: () => _controller.speakPhrase(item),
          onToggleFavorite: () => _controller.toggleFavorite(item),
          onEdit: () => _openEditSheet(item),
          onDelete: () => _confirmDelete(item),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            button: true,
            label: isSpeaking
                ? 'Stop speaking ${item.label}'
                : 'Speak ${item.label}',
            child: OutlinedButton.icon(
              key: ValueKey<String>('speak_phrase_${item.id}'),
              onPressed: isSpeaking
                  ? _controller.stopSpeech
                  : () => _controller.speakPhrase(item),
              icon: Icon(
                isSpeaking
                    ? Icons.stop_circle_outlined
                    : Icons.volume_up_outlined,
              ),
              label: Text(isSpeaking ? 'Stop' : 'Speak'),
            ),
          ),
        ),
      ],
    );
  }
}
