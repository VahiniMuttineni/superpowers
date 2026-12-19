// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../core/services/app_shell_contract.dart';
import '../../../core/services/preferences_service.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';
import '../providers/accessibility_profile_controller.dart';
import '../widgets/alert_channel_warning_dialog.dart';
import '../widgets/conflict_resolution_banner.dart';
import '../widgets/preference_toggle_tile.dart';

/// Profile & shared accessibility preferences screen (`/accessibility/preferences`).
///
/// Consumes Member 1's [PreferencesService] and [AccessibilityProfileService]
/// exclusively via [AccessibilityProfileController].
class AccessibilityProfileScreen extends StatefulWidget {
  const AccessibilityProfileScreen({
    super.key,
    this.controller,
    this.onSignInRequested,
    this.allowDisablingAllAlertChannels = true,
  });

  /// Optional externally owned controller (for tests).
  final AccessibilityProfileController? controller;

  /// Optional callback invoked when a guest taps Sign in.
  final VoidCallback? onSignInRequested;

  /// Passed through to [AlertChannelWarningDialog.show].
  final bool allowDisablingAllAlertChannels;

  @override
  State<AccessibilityProfileScreen> createState() =>
      _AccessibilityProfileScreenState();
}

class _AccessibilityProfileScreenState
    extends State<AccessibilityProfileScreen> {
  AccessibilityProfileController? _ownedController;
  bool _initialized = false;

  AccessibilityProfileController get _controller =>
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
      _ownedController = AccessibilityProfileController(
        profileService: deps.accessibilityProfileService,
        preferencesService: deps.preferencesService,
      );
    }
    _controller.load();
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  Future<void> _applyDraft(UserPreferencesDraft nextDraft) async {
    if (_controller.wouldDisableAllAlerts(nextDraft) &&
        !_controller.currentPreferences.allAlertsDisabled) {
      final confirmed = await AlertChannelWarningDialog.show(
        context,
        allowOverride: widget.allowDisablingAllAlertChannels,
      );
      if (!confirmed || !mounted) {
        return;
      }
    }

    final ok = await _controller.updatePreferences(nextDraft);
    if (!ok && mounted && _controller.validationError != null) {
      _showMessage(_controller.validationError!);
    }
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset preferences?'),
        content: const Text(
          'Restore display, sensory, language, and alert settings to their accessible defaults?',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_reset_preferences_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _controller.resetToDefaults();
      if (mounted) {
        _showMessage('Preferences reset to defaults.');
      }
    }
  }

  Future<void> _editLocale({required bool isVoiceLocale}) async {
    final current = isVoiceLocale
        ? (_controller.currentPreferences.voiceLocale ?? '')
        : _controller.currentPreferences.preferredLanguage;

    final updated = await showDialog<String?>(
      context: context,
      builder: (_) => _LocaleEditDialog(
        isVoiceLocale: isVoiceLocale,
        initialValue: current,
        baseDraft: _controller.currentPreferences,
      ),
    );

    if (updated == null || !mounted) {
      return;
    }

    final draft = isVoiceLocale
        ? _controller.currentPreferences.copyWith(
            voiceLocale: updated,
            clearVoiceLocale: updated.trim().isEmpty,
          )
        : _controller.currentPreferences.copyWith(preferredLanguage: updated);
    await _applyDraft(draft);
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
      appBar: AppBar(title: const Text('Profile & Preferences')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final prefState = _controller.preferencesState;
            final draft = prefState.current;

            return LayoutBuilder(
              builder: (context, constraints) {
                final maxWidth = constraints.maxWidth >= 760 ? 780.0 : 580.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(a11y.pagePadding),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildProfileCard(a11y, colors, textTheme),
                          if (prefState.hasConflict &&
                              prefState.conflictServerCopy != null) ...<Widget>[
                            SizedBox(height: a11y.sectionSpacing),
                            ConflictResolutionBanner(
                              localDraft: draft,
                              serverCopy: prefState.conflictServerCopy!,
                              baseServerVersion: prefState.baseServerVersion,
                              isBusy: prefState.isSyncing,
                              onKeepLocal: () =>
                                  _controller.resolveConflict(keepLocal: true),
                              onUseServer: () =>
                                  _controller.resolveConflict(keepLocal: false),
                            ),
                          ],
                          SizedBox(height: a11y.sectionSpacing),
                          _buildSyncStatusCard(
                            prefState,
                            a11y,
                            colors,
                            textTheme,
                          ),
                          SizedBox(height: a11y.sectionSpacing),
                          const SamanvayaSectionHeader(
                            eyebrow: 'COMFORT & DISPLAY',
                            title: 'Sensory & display preferences',
                          ),
                          SizedBox(height: a11y.itemSpacing),
                          PreferenceToggleTile(
                            key: const Key('pref_sensory_friendly'),
                            icon: Icons.spa_outlined,
                            title: 'Sensory-friendly mode',
                            description:
                                'Calmer palette, softer motion, gentler feedback cues.',
                            value: draft.sensoryFriendlyMode,
                            onChanged: (value) => _applyDraft(
                              draft.copyWith(sensoryFriendlyMode: value),
                            ),
                          ),
                          SizedBox(height: a11y.itemSpacing),
                          PreferenceToggleTile(
                            key: const Key('pref_simplified_layout'),
                            icon: Icons.dashboard_customize_outlined,
                            title: 'Simplified layout',
                            description:
                                'Extra breathing room and fewer extra badges.',
                            value: draft.simplifiedLayout,
                            onChanged: (value) => _applyDraft(
                              draft.copyWith(simplifiedLayout: value),
                            ),
                          ),
                          SizedBox(height: a11y.itemSpacing),
                          PreferenceToggleTile(
                            key: const Key('pref_reduce_motion'),
                            icon: Icons.motion_photos_off_outlined,
                            title: 'Reduce motion',
                            description:
                                'Disable or minimize transitions and animated bars.',
                            value: draft.reduceMotion,
                            onChanged: (value) => _applyDraft(
                              draft.copyWith(reduceMotion: value),
                            ),
                          ),
                          SizedBox(height: a11y.itemSpacing),
                          PreferenceToggleTile(
                            key: const Key('pref_high_contrast'),
                            icon: Icons.contrast_outlined,
                            title: 'High contrast',
                            description:
                                'Stronger foreground/background contrast and borders.',
                            value: draft.highContrast,
                            onChanged: (value) => _applyDraft(
                              draft.copyWith(highContrast: value),
                            ),
                          ),
                          SizedBox(height: a11y.itemSpacing),
                          _buildTextScaleCard(draft, a11y, textTheme),
                          SizedBox(height: a11y.sectionSpacing),
                          const SamanvayaSectionHeader(
                            eyebrow: 'COMMUNICATION',
                            title: 'Language & captions',
                          ),
                          SizedBox(height: a11y.itemSpacing),
                          _buildLanguageCard(draft, a11y, textTheme),
                          SizedBox(height: a11y.itemSpacing),
                          PreferenceToggleTile(
                            key: const Key('pref_captions_enabled'),
                            icon: Icons.closed_caption_outlined,
                            title: 'Live captions',
                            description:
                                'Show text captions when supported by communication tools.',
                            value: draft.captionsEnabled,
                            onChanged: (value) => _applyDraft(
                              draft.copyWith(captionsEnabled: value),
                            ),
                          ),
                          SizedBox(height: a11y.sectionSpacing),
                          const SamanvayaSectionHeader(
                            eyebrow: 'NOTIFICATIONS',
                            title: 'Alert delivery channels',
                          ),
                          SizedBox(height: a11y.itemSpacing),
                          PreferenceToggleTile(
                            key: const Key('pref_audio_alerts'),
                            icon: Icons.volume_up_outlined,
                            title: 'Audio alerts',
                            description:
                                'Spoken or sound-based alerts (explicit AAC speech stays available).',
                            value: draft.audioAlertsEnabled,
                            onChanged: (value) => _applyDraft(
                              draft.copyWith(audioAlertsEnabled: value),
                            ),
                          ),
                          SizedBox(height: a11y.itemSpacing),
                          PreferenceToggleTile(
                            key: const Key('pref_haptic_alerts'),
                            icon: Icons.vibration_outlined,
                            title: 'Haptic alerts',
                            description:
                                'Vibration cues where supported by hardware.',
                            value: draft.hapticAlertsEnabled,
                            onChanged: (value) => _applyDraft(
                              draft.copyWith(hapticAlertsEnabled: value),
                            ),
                          ),
                          SizedBox(height: a11y.itemSpacing),
                          PreferenceToggleTile(
                            key: const Key('pref_visual_alerts'),
                            icon: Icons.visibility_outlined,
                            title: 'Visual alerts',
                            description:
                                'On-screen alert banners and environmental advisories.',
                            value: draft.visualAlertsEnabled,
                            onChanged: (value) => _applyDraft(
                              draft.copyWith(visualAlertsEnabled: value),
                            ),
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

  Widget _buildProfileCard(
    AccessibilityThemeExtension a11y,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    final profile = _controller.profile;
    return SamanvayaHeroPanel(
      eyebrow: profile.isGuest
          ? 'LOCAL GUEST PROFILE'
          : 'AUTHENTICATED PROFILE',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: a11y.onHeroSurface.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: a11y.onHeroSurface.withValues(alpha: 0.24),
                      width: a11y.borderWidth,
                    ),
                  ),
                  child: Icon(
                    profile.isGuest
                        ? Icons.person_outline
                        : Icons.verified_user_outlined,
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
                      profile.displayName,
                      style: textTheme.headlineSmall?.copyWith(
                        color: a11y.onHeroSurface,
                      ),
                    ),
                    if (profile.email != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        profile.email!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: a11y.onHeroMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        SamanvayaStatusPill(
                          label: profile.isGuest ? 'Guest mode' : 'Signed in',
                          icon: profile.isGuest
                              ? Icons.person_outline
                              : Icons.verified_outlined,
                          backgroundColor: a11y.onHeroSurface.withValues(
                            alpha: 0.12,
                          ),
                          foregroundColor: a11y.onHeroSurface,
                          borderColor: a11y.onHeroSurface.withValues(
                            alpha: 0.28,
                          ),
                        ),
                        if (!_controller.canEditProfile)
                          SamanvayaStatusPill(
                            label: 'Profile read-only',
                            icon: Icons.lock_outline,
                            backgroundColor: a11y.onHeroSurface.withValues(
                              alpha: 0.08,
                            ),
                            foregroundColor: a11y.onHeroMuted,
                            borderColor: a11y.onHeroSurface.withValues(
                              alpha: 0.22,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_controller.profileError != null) ...<Widget>[
            SizedBox(height: a11y.itemSpacing),
            Text(
              _controller.profileError!,
              style: textTheme.bodySmall?.copyWith(color: a11y.onHeroSurface),
            ),
          ],
          if (profile.isGuest && widget.onSignInRequested != null) ...<Widget>[
            SizedBox(height: a11y.itemSpacing),
            OutlinedButton.icon(
              key: const Key('profile_sign_in_button'),
              style: OutlinedButton.styleFrom(
                foregroundColor: a11y.onHeroSurface,
                side: BorderSide(
                  color: a11y.onHeroSurface.withValues(alpha: 0.55),
                  width: a11y.borderWidth,
                ),
              ),
              onPressed: widget.onSignInRequested,
              icon: const Icon(Icons.login),
              label: const Text('Sign in to sync'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSyncStatusCard(
    PreferencesState prefState,
    AccessibilityThemeExtension a11y,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    final statusLabel = prefState.isSyncing
        ? 'Syncing preferences…'
        : prefState.hasConflict
        ? 'Conflict needs your choice'
        : prefState.isDirty
        ? 'Unsynced local changes'
        : prefState.baseServerVersion != null
        ? 'Synced (v${prefState.baseServerVersion})'
        : 'Local guest preferences';

    final isSynced =
        !prefState.hasConflict && !prefState.isDirty && !prefState.isSyncing;
    final iconBg = prefState.hasConflict
        ? colors.errorContainer
        : (prefState.isDirty ? a11y.accentSoft : a11y.successSoft);
    final iconFg = prefState.hasConflict
        ? colors.onErrorContainer
        : (prefState.isDirty ? colors.onSurface : a11y.success);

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
                      color: iconBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: a11y.highContrast
                            ? colors.onSurface
                            : (isSynced
                                  ? a11y.success.withValues(alpha: 0.35)
                                  : a11y.subtleBorder),
                        width: a11y.borderWidth,
                      ),
                    ),
                    child: Icon(
                      prefState.hasConflict
                          ? Icons.sync_problem_outlined
                          : prefState.isDirty
                          ? Icons.cloud_upload_outlined
                          : Icons.cloud_done_outlined,
                      size: 20,
                      color: iconFg,
                    ),
                  ),
                ),
                SizedBox(width: a11y.itemSpacing),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SamanvayaEyebrow('SYNC STATUS'),
                      const SizedBox(height: 2),
                      Text(statusLabel, style: textTheme.titleMedium),
                    ],
                  ),
                ),
              ],
            ),
            if (prefState.errorMessage != null &&
                !prefState.hasConflict) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                prefState.errorMessage!,
                style: textTheme.bodySmall?.copyWith(color: colors.error),
              ),
            ],
            SizedBox(height: a11y.itemSpacing),
            Wrap(
              spacing: a11y.itemSpacing,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  key: const Key('pref_sync_button'),
                  onPressed: prefState.isSyncing
                      ? null
                      : _controller.syncWithServer,
                  icon: const Icon(Icons.sync),
                  label: const Text('Sync now'),
                ),
                TextButton.icon(
                  key: const Key('pref_reset_button'),
                  onPressed: _confirmReset,
                  icon: const Icon(Icons.restore),
                  label: const Text('Reset to defaults'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextScaleCard(
    UserPreferencesDraft draft,
    AccessibilityThemeExtension a11y,
    TextTheme textTheme,
  ) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(a11y.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Text size: ${draft.textScale.toStringAsFixed(1)}×',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Adjust text scaling between 0.8× and 2.0×.',
              style: textTheme.bodySmall,
            ),
            Slider(
              key: const Key('pref_text_scale_slider'),
              min: PreferencesValidation.minTextScale,
              max: PreferencesValidation.maxTextScale,
              divisions: 12,
              value: draft.textScale.clamp(
                PreferencesValidation.minTextScale,
                PreferencesValidation.maxTextScale,
              ),
              label: '${draft.textScale.toStringAsFixed(1)}×',
              onChanged: (value) => _applyDraft(
                draft.copyWith(textScale: (value * 10).round() / 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageCard(
    UserPreferencesDraft draft,
    AccessibilityThemeExtension a11y,
    TextTheme textTheme,
  ) {
    return Card(
      child: Column(
        children: <Widget>[
          ListTile(
            key: const Key('pref_language_tile'),
            leading: const ExcludeSemantics(child: Icon(Icons.language)),
            title: Text('Preferred language', style: textTheme.titleMedium),
            subtitle: Text(draft.preferredLanguage),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _editLocale(isVoiceLocale: false),
          ),
          const Divider(height: 1),
          ListTile(
            key: const Key('pref_voice_locale_tile'),
            leading: const ExcludeSemantics(
              child: Icon(Icons.record_voice_over_outlined),
            ),
            title: Text('Voice locale', style: textTheme.titleMedium),
            subtitle: Text(draft.voiceLocale ?? 'Match preferred language'),
            trailing: const Icon(Icons.edit_outlined),
            onTap: () => _editLocale(isVoiceLocale: true),
          ),
        ],
      ),
    );
  }
}

class _LocaleEditDialog extends StatefulWidget {
  const _LocaleEditDialog({
    required this.isVoiceLocale,
    required this.initialValue,
    required this.baseDraft,
  });

  final bool isVoiceLocale;
  final String initialValue;
  final UserPreferencesDraft baseDraft;

  @override
  State<_LocaleEditDialog> createState() => _LocaleEditDialogState();
}

class _LocaleEditDialogState extends State<_LocaleEditDialog> {
  late final TextEditingController _textController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _save() {
    final raw = _textController.text.trim();
    final draft = widget.isVoiceLocale
        ? widget.baseDraft.copyWith(
            voiceLocale: raw,
            clearVoiceLocale: raw.isEmpty,
          )
        : widget.baseDraft.copyWith(preferredLanguage: raw);
    try {
      PreferencesValidation.validateAndNormalize(draft);
      Navigator.of(context).pop(raw);
    } on PreferencesValidationException catch (e) {
      setState(() {
        _errorText = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isVoiceLocale ? 'Voice locale (optional)' : 'Preferred language',
      ),
      content: TextField(
        key: Key(
          widget.isVoiceLocale
              ? 'voice_locale_dialog_field'
              : 'preferred_language_dialog_field',
        ),
        controller: _textController,
        decoration: InputDecoration(
          labelText: 'BCP-47 tag',
          hintText: widget.isVoiceLocale
              ? 'e.g., en-US or blank for default'
              : 'en',
          errorText: _errorText,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('locale_dialog_save_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
