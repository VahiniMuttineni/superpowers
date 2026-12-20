// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../models/sensory_profile.dart';
import '../widgets/alert_channel_warning_dialog.dart';
import '../widgets/preference_toggle_tile.dart';
import '../widgets/quick_phrase_editor_sheet.dart';
import '../widgets/quick_phrase_tile.dart';

/// Local UI-only preview record for [AccessibilityHomeScreen] quick phrases.
///
/// Does not represent or duplicate Member 1's pending `QuickPhraseService` or
/// `QuickPhraseItem` contract.
@immutable
class LocalQuickPhrasePreview {
  const LocalQuickPhrasePreview({
    required this.id,
    required this.label,
    required this.phraseText,
    this.category = 'general',
    this.isFavorite = false,
  });

  final String id;
  final String label;
  final String phraseText;
  final String category;
  final bool isFavorite;

  LocalQuickPhrasePreview copyWith({
    String? label,
    String? phraseText,
    String? category,
    bool? isFavorite,
  }) {
    return LocalQuickPhrasePreview(
      id: id,
      label: label ?? this.label,
      phraseText: phraseText ?? this.phraseText,
      category: category ?? this.category,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}

/// Callback-driven Accessibility Hub screen (`/accessibility`).
///
/// Integrates zero shared services (`PreferencesService`, `QuickPhraseService`,
/// `AccessibilityProfileService`, TTS, or `AppDependencies`). All state updates
/// stay local or emit through optional callbacks.
class AccessibilityHomeScreen extends StatefulWidget {
  const AccessibilityHomeScreen({
    super.key,
    this.initialSensoryProfile = const SensoryProfile.defaults(),
    this.onSensoryProfileChanged,
    this.initialAudioAlertsEnabled = true,
    this.initialHapticAlertsEnabled = true,
    this.initialVisualAlertsEnabled = true,
    this.onAlertChannelsChanged,
    this.onOpenProfile,
    this.onOpenQuickPhrases,
    this.onOpenVisualSchedule,
    this.onOpenEnvironmental,
    this.initialQuickPhrases,
    this.onQuickPhraseSelected,
    this.heroSubtitle,
    this.quickPhrasesSection,
    this.showQuickPhrasesSection = true,
    this.showVisualScheduleCard = true,
    this.pageTitle = 'Accessibility',
    this.heroEyebrow = 'ACCESSIBILITY HUB',
    this.environmentalButtonLabel = 'Environmental & weather',
    this.allowDisablingAllAlertChannels = true,
  });

  final SensoryProfile initialSensoryProfile;
  final ValueChanged<SensoryProfile>? onSensoryProfileChanged;

  final bool initialAudioAlertsEnabled;
  final bool initialHapticAlertsEnabled;
  final bool initialVisualAlertsEnabled;
  final void Function({
    required bool audioEnabled,
    required bool hapticEnabled,
    required bool visualEnabled,
  })?
  onAlertChannelsChanged;

  /// Optional navigation callback to Profile & Preferences (`/accessibility/preferences`).
  final VoidCallback? onOpenProfile;

  /// Optional navigation callback to the AAC Quick Phrases board (`/accessibility/aac`).
  final VoidCallback? onOpenQuickPhrases;

  /// Optional navigation callback to Visual Schedules (`/accessibility/schedules`).
  final VoidCallback? onOpenVisualSchedule;

  /// Optional navigation callback to Environmental features (`/environmental`).
  final VoidCallback? onOpenEnvironmental;

  final List<LocalQuickPhrasePreview>? initialQuickPhrases;
  final ValueChanged<LocalQuickPhrasePreview>? onQuickPhraseSelected;

  /// Optional subtitle override when embedded with live shared services.
  final String? heroSubtitle;

  /// Optional replacement widget for the quick-phrases section when backed by
  /// the shared `QuickPhraseService` and `SpeechCoordinator`.
  final Widget? quickPhrasesSection;

  /// Controls whether the quick-phrases section is rendered (hidden in Visual
  /// and Hearing Assistance profiles).
  final bool showQuickPhrasesSection;

  /// Controls whether the visual schedule card is rendered.
  final bool showVisualScheduleCard;

  /// AppBar title override for profile-specific Settings views.
  final String pageTitle;

  /// Eyebrow override inside the overview hero panel.
  final String heroEyebrow;

  /// Label override for the environmental/navigation shortcut button.
  final String environmentalButtonLabel;

  /// Passed through to [AlertChannelWarningDialog.show].
  final bool allowDisablingAllAlertChannels;

  @override
  State<AccessibilityHomeScreen> createState() =>
      _AccessibilityHomeScreenState();
}

class _AccessibilityHomeScreenState extends State<AccessibilityHomeScreen> {
  static const List<LocalQuickPhrasePreview> _defaultPhrases =
      <LocalQuickPhrasePreview>[
        LocalQuickPhrasePreview(
          id: 'phrase-help',
          label: 'Need help',
          phraseText: 'Could you please assist me for a moment?',
          category: 'needs',
          isFavorite: true,
        ),
        LocalQuickPhrasePreview(
          id: 'phrase-repeat',
          label: 'Please repeat',
          phraseText: 'Could you repeat that more slowly, please?',
          category: 'greetings',
        ),
        LocalQuickPhrasePreview(
          id: 'phrase-quiet',
          label: 'Quieter space',
          phraseText: 'I would appreciate a quieter place to talk.',
          category: 'needs',
        ),
      ];

  late SensoryProfile _sensoryProfile;
  late bool _audioEnabled;
  late bool _hapticEnabled;
  late bool _visualEnabled;
  late List<LocalQuickPhrasePreview> _phrases;
  String? _selectedPhraseId;

  @override
  void initState() {
    super.initState();
    _sensoryProfile = widget.initialSensoryProfile;
    _audioEnabled = widget.initialAudioAlertsEnabled;
    _hapticEnabled = widget.initialHapticAlertsEnabled;
    _visualEnabled = widget.initialVisualAlertsEnabled;
    _phrases = List<LocalQuickPhrasePreview>.from(
      widget.initialQuickPhrases ?? _defaultPhrases,
    );
  }

  void _updateSensory(SensoryProfile next) {
    final clamped = next.clamped();
    setState(() {
      _sensoryProfile = clamped;
    });
    widget.onSensoryProfileChanged?.call(clamped);
  }

  Future<void> _updateAlertChannel({
    bool? audio,
    bool? haptic,
    bool? visual,
  }) async {
    final nextAudio = audio ?? _audioEnabled;
    final nextHaptic = haptic ?? _hapticEnabled;
    final nextVisual = visual ?? _visualEnabled;

    if (!nextAudio && !nextHaptic && !nextVisual) {
      final confirmed = await AlertChannelWarningDialog.show(
        context,
        allowOverride: widget.allowDisablingAllAlertChannels,
      );
      if (!confirmed || !mounted) {
        return;
      }
    }

    setState(() {
      _audioEnabled = nextAudio;
      _hapticEnabled = nextHaptic;
      _visualEnabled = nextVisual;
    });
    widget.onAlertChannelsChanged?.call(
      audioEnabled: nextAudio,
      hapticEnabled: nextHaptic,
      visualEnabled: nextVisual,
    );
  }

  Future<void> _addQuickPhrase() async {
    final value = await QuickPhraseEditorSheet.show(context);
    if (value == null || !mounted) {
      return;
    }

    setState(() {
      _phrases.add(
        LocalQuickPhrasePreview(
          id: 'phrase-${DateTime.now().microsecondsSinceEpoch}',
          label: value.label,
          phraseText: value.phraseText,
          category: value.category,
          isFavorite: value.isFavorite,
        ),
      );
    });
  }

  Future<void> _editQuickPhrase(LocalQuickPhrasePreview phrase) async {
    final value = await QuickPhraseEditorSheet.show(
      context,
      initialLabel: phrase.label,
      initialPhraseText: phrase.phraseText,
      initialCategory: phrase.category,
      initialIsFavorite: phrase.isFavorite,
      isEditing: true,
    );
    if (value == null || !mounted) {
      return;
    }

    setState(() {
      final index = _phrases.indexWhere((item) => item.id == phrase.id);
      if (index >= 0) {
        _phrases[index] = phrase.copyWith(
          label: value.label,
          phraseText: value.phraseText,
          category: value.category,
          isFavorite: value.isFavorite,
        );
      }
    });
  }

  void _deleteQuickPhrase(LocalQuickPhrasePreview phrase) {
    setState(() {
      _phrases.removeWhere((item) => item.id == phrase.id);
      if (_selectedPhraseId == phrase.id) {
        _selectedPhraseId = null;
      }
    });
  }

  void _togglePhraseFavorite(LocalQuickPhrasePreview phrase) {
    setState(() {
      final index = _phrases.indexWhere((item) => item.id == phrase.id);
      if (index >= 0) {
        _phrases[index] = phrase.copyWith(isFavorite: !phrase.isFavorite);
      }
    });
  }

  void _selectPhrase(LocalQuickPhrasePreview phrase) {
    setState(() {
      _selectedPhraseId = phrase.id;
    });
    widget.onQuickPhraseSelected?.call(phrase);
  }

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(widget.pageTitle)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 760;
            final maxWidth = isWide ? 960.0 : 580.0;

            return SingleChildScrollView(
              padding: EdgeInsets.all(a11y.pagePadding),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      _buildOverviewCard(
                        a11y: a11y,
                        colors: colors,
                        textTheme: textTheme,
                      ),
                      if (widget.onOpenProfile != null ||
                          widget.onOpenQuickPhrases != null ||
                          widget.onOpenEnvironmental != null) ...<Widget>[
                        SizedBox(height: a11y.sectionSpacing),
                        _buildQuickNavigationCard(
                          a11y: a11y,
                          colors: colors,
                          textTheme: textTheme,
                        ),
                      ],
                      if (widget.showVisualScheduleCard) ...<Widget>[
                        SizedBox(height: a11y.sectionSpacing),
                        _buildVisualScheduleCard(
                          a11y: a11y,
                          colors: colors,
                          textTheme: textTheme,
                        ),
                      ],
                      SizedBox(height: a11y.sectionSpacing),
                      _buildSensorySection(a11y: a11y, textTheme: textTheme),
                      SizedBox(height: a11y.sectionSpacing),
                      _buildAlertChannelsSection(
                        a11y: a11y,
                        textTheme: textTheme,
                      ),
                      if (widget.showQuickPhrasesSection) ...<Widget>[
                        SizedBox(height: a11y.sectionSpacing),
                        widget.quickPhrasesSection ??
                            _buildQuickPhrasesSection(
                              a11y: a11y,
                              colors: colors,
                              textTheme: textTheme,
                              isWide: isWide,
                            ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOverviewCard({
    required AccessibilityThemeExtension a11y,
    required ColorScheme colors,
    required TextTheme textTheme,
  }) {
    return SamanvayaHeroPanel(
      eyebrow: widget.heroEyebrow,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: a11y.onHeroSurface.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: a11y.onHeroSurface.withValues(alpha: 0.2),
                  width: a11y.borderWidth,
                ),
              ),
              child: Icon(
                Icons.accessibility_new_outlined,
                size: 24,
                color: a11y.onHeroSurface,
              ),
            ),
          ),
          SizedBox(width: a11y.itemSpacing),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Personalize your experience',
                  style: textTheme.headlineSmall?.copyWith(
                    color: a11y.onHeroSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.heroSubtitle ??
                      'Adjust sensory comfort, alert delivery, visual routines, '
                          'and quick phrases. Local preview controls emit callbacks '
                          'only until shared services are connected.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: a11y.onHeroMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickNavigationCard({
    required AccessibilityThemeExtension a11y,
    required ColorScheme colors,
    required TextTheme textTheme,
  }) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(a11y.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const SamanvayaEyebrow('QUICK NAVIGATION'),
            const SizedBox(height: 4),
            Text('Accessibility tools', style: textTheme.titleMedium),
            SizedBox(height: a11y.itemSpacing),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if (widget.onOpenProfile != null)
                  OutlinedButton.icon(
                    key: const Key('home_open_profile_button'),
                    onPressed: widget.onOpenProfile,
                    icon: const Icon(Icons.person_outline),
                    label: const Text('Profile & preferences'),
                  ),
                if (widget.onOpenQuickPhrases != null)
                  OutlinedButton.icon(
                    key: const Key('home_open_quick_phrases_button'),
                    onPressed: widget.onOpenQuickPhrases,
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: const Text('AAC Quick phrases'),
                  ),
                if (widget.onOpenEnvironmental != null)
                  OutlinedButton.icon(
                    key: const Key('home_open_environmental_button'),
                    onPressed: widget.onOpenEnvironmental,
                    icon: const Icon(Icons.cloud_outlined),
                    label: Text(widget.environmentalButtonLabel),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisualScheduleCard({
    required AccessibilityThemeExtension a11y,
    required ColorScheme colors,
    required TextTheme textTheme,
  }) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(a11y.cardPadding),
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
                      color: a11y.secondarySurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: a11y.highContrast
                            ? colors.onSurface
                            : a11y.subtleBorder,
                        width: a11y.borderWidth,
                      ),
                    ),
                    child: Icon(
                      Icons.event_note_outlined,
                      size: 20,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                SizedBox(width: a11y.itemSpacing),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SamanvayaEyebrow('DAILY ROUTINE'),
                      const SizedBox(height: 2),
                      Text('Visual Schedule', style: textTheme.titleMedium),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: a11y.itemSpacing / 2),
            Text(
              'Step-by-step daily routine cards stored locally on your device.',
              style: textTheme.bodyMedium,
            ),
            SizedBox(height: a11y.itemSpacing),
            FilledButton.icon(
              key: const Key('open_visual_schedule_button'),
              onPressed: () {
                final callback = widget.onOpenVisualSchedule;
                if (callback != null) {
                  callback();
                  return;
                }
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Visual schedule route is not connected in this preview.',
                      ),
                    ),
                  );
              },
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Open visual schedule'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorySection({
    required AccessibilityThemeExtension a11y,
    required TextTheme textTheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SamanvayaSectionHeader(
          eyebrow: 'COMFORT & DISPLAY',
          title: 'Sensory & display preferences',
        ),
        SizedBox(height: a11y.itemSpacing),
        PreferenceToggleTile(
          key: const Key('toggle_sensory_friendly'),
          icon: Icons.spa_outlined,
          title: 'Sensory-friendly mode',
          description: 'Calmer accents, lower flash intensity, gentler cues.',
          value: _sensoryProfile.sensoryFriendlyMode,
          onChanged: (value) => _updateSensory(
            _sensoryProfile.copyWith(sensoryFriendlyMode: value),
          ),
        ),
        SizedBox(height: a11y.itemSpacing),
        PreferenceToggleTile(
          key: const Key('toggle_simplified_layout'),
          icon: Icons.dashboard_customize_outlined,
          title: 'Simplified layout',
          description: 'More breathing room and fewer extra badges.',
          value: _sensoryProfile.simplifiedLayout,
          onChanged: (value) =>
              _updateSensory(_sensoryProfile.copyWith(simplifiedLayout: value)),
        ),
        SizedBox(height: a11y.itemSpacing),
        PreferenceToggleTile(
          key: const Key('toggle_reduce_motion'),
          icon: Icons.motion_photos_off_outlined,
          title: 'Reduce motion',
          description: 'Minimize transitions and animated indicators.',
          value: _sensoryProfile.reduceMotion,
          onChanged: (value) =>
              _updateSensory(_sensoryProfile.copyWith(reduceMotion: value)),
        ),
        SizedBox(height: a11y.itemSpacing),
        PreferenceToggleTile(
          key: const Key('toggle_high_contrast'),
          icon: Icons.contrast_outlined,
          title: 'High contrast',
          description: 'Stronger text contrast and thicker control borders.',
          value: _sensoryProfile.highContrast,
          onChanged: (value) =>
              _updateSensory(_sensoryProfile.copyWith(highContrast: value)),
        ),
        SizedBox(height: a11y.itemSpacing),
        Card(
          child: Padding(
            padding: EdgeInsets.all(a11y.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Text size: ${_sensoryProfile.textScale.toStringAsFixed(1)}×',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Adjust text scaling between 0.8× and 2.0×.',
                  style: textTheme.bodySmall,
                ),
                Slider(
                  key: const Key('text_scale_slider'),
                  min: SensoryProfile.minTextScale,
                  max: SensoryProfile.maxTextScale,
                  divisions: 12,
                  value: _sensoryProfile.textScale.clamp(
                    SensoryProfile.minTextScale,
                    SensoryProfile.maxTextScale,
                  ),
                  label: '${_sensoryProfile.textScale.toStringAsFixed(1)}×',
                  onChanged: (value) => _updateSensory(
                    _sensoryProfile.copyWith(
                      textScale: (value * 10).round() / 10,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAlertChannelsSection({
    required AccessibilityThemeExtension a11y,
    required TextTheme textTheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SamanvayaSectionHeader(
          eyebrow: 'NOTIFICATIONS',
          title: 'Alert delivery channels',
        ),
        SizedBox(height: a11y.itemSpacing),
        PreferenceToggleTile(
          key: const Key('toggle_audio_alerts'),
          icon: Icons.volume_up_outlined,
          title: 'Audio alerts',
          description: 'Spoken or sound-based assistive notifications.',
          value: _audioEnabled,
          onChanged: (value) => _updateAlertChannel(audio: value),
        ),
        SizedBox(height: a11y.itemSpacing),
        PreferenceToggleTile(
          key: const Key('toggle_haptic_alerts'),
          icon: Icons.vibration_outlined,
          title: 'Haptic alerts',
          description: 'Vibration cues where supported by hardware.',
          value: _hapticEnabled,
          onChanged: (value) => _updateAlertChannel(haptic: value),
        ),
        SizedBox(height: a11y.itemSpacing),
        PreferenceToggleTile(
          key: const Key('toggle_visual_alerts'),
          icon: Icons.visibility_outlined,
          title: 'Visual alerts',
          description: 'On-screen banners and status advisories.',
          value: _visualEnabled,
          onChanged: (value) => _updateAlertChannel(visual: value),
        ),
      ],
    );
  }

  Widget _buildQuickPhrasesSection({
    required AccessibilityThemeExtension a11y,
    required ColorScheme colors,
    required TextTheme textTheme,
    required bool isWide,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SamanvayaSectionHeader(
          eyebrow: 'AAC PREVIEW',
          title: 'Quick phrases (local preview)',
          trailing: OutlinedButton.icon(
            key: const Key('add_quick_phrase_button'),
            onPressed: _addQuickPhrase,
            icon: const Icon(Icons.add),
            label: const Text('Add phrase'),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Select a phrase card for local preview. Speech output waits for '
          'the shared TTS contract.',
          style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
        SizedBox(height: a11y.itemSpacing),
        if (_phrases.isEmpty)
          Card(
            child: Padding(
              padding: EdgeInsets.all(a11y.cardPadding),
              child: Text(
                'No quick phrases added yet. Use "Add phrase" to create one.',
                style: textTheme.bodyMedium,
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
                children: _phrases
                    .map(
                      (phrase) => SizedBox(
                        width: tileWidth,
                        child: QuickPhraseTile(
                          key: ValueKey<String>(phrase.id),
                          label: phrase.label,
                          phraseText: phrase.phraseText,
                          category: phrase.category,
                          isFavorite: phrase.isFavorite,
                          isSelected: _selectedPhraseId == phrase.id,
                          onTap: () => _selectPhrase(phrase),
                          onToggleFavorite: () => _togglePhraseFavorite(phrase),
                          onEdit: () => _editQuickPhrase(phrase),
                          onDelete: () => _deleteQuickPhrase(phrase),
                        ),
                      ),
                    )
                    .toList(growable: false),
              );
            },
          )
        else
          for (var i = 0; i < _phrases.length; i++) ...<Widget>[
            QuickPhraseTile(
              key: ValueKey<String>(_phrases[i].id),
              label: _phrases[i].label,
              phraseText: _phrases[i].phraseText,
              category: _phrases[i].category,
              isFavorite: _phrases[i].isFavorite,
              isSelected: _selectedPhraseId == _phrases[i].id,
              onTap: () => _selectPhrase(_phrases[i]),
              onToggleFavorite: () => _togglePhraseFavorite(_phrases[i]),
              onEdit: () => _editQuickPhrase(_phrases[i]),
              onDelete: () => _deleteQuickPhrase(_phrases[i]),
            ),
            if (i < _phrases.length - 1) SizedBox(height: a11y.itemSpacing),
          ],
      ],
    );
  }
}
