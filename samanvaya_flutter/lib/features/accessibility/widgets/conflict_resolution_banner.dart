// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../../app/theme/accessibility_theme_extension.dart';
import '../../../core/services/preferences_service.dart';
import '../../../shared/widgets/samanvaya_editorial.dart';

/// Accessible banner displayed when `PreferencesService` reports an
/// optimistic-concurrency conflict between local edits and the server copy.
///
/// Always preserves unsynced local edits until the user chooses explicitly.
class ConflictResolutionBanner extends StatelessWidget {
  const ConflictResolutionBanner({
    super.key,
    required this.localDraft,
    required this.serverCopy,
    this.baseServerVersion,
    this.isBusy = false,
    required this.onKeepLocal,
    required this.onUseServer,
  });

  final UserPreferencesDraft localDraft;
  final UserPreferencesSnapshot serverCopy;
  final int? baseServerVersion;
  final bool isBusy;
  final VoidCallback onKeepLocal;
  final VoidCallback onUseServer;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);
    final differences = _diffLabels(localDraft, serverCopy.values);

    return Semantics(
      liveRegion: true,
      container: true,
      label:
          'Preference sync conflict detected. Your local changes are preserved. '
          'Choose Keep my changes or Use server copy.',
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(a11y.cardPadding),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(a11y.cardRadius),
          border: Border.all(
            color: a11y.highContrast
                ? colors.onSurface
                : colors.error.withValues(alpha: 0.4),
            width: a11y.borderWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.onErrorContainer.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.sync_problem_outlined,
                      size: 22,
                      color: colors.onErrorContainer,
                    ),
                  ),
                ),
                SizedBox(width: a11y.itemSpacing),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SamanvayaEyebrow(
                        'SYNC CONFLICT',
                        color: colors.onErrorContainer,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Preference sync conflict',
                        style: textTheme.titleMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your unsynced local edits (base v${baseServerVersion ?? 'none'}) '
                        'differ from the newer server copy (v${serverCopy.version}). '
                        'Nothing has been overwritten.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (differences.isNotEmpty) ...<Widget>[
              SizedBox(height: a11y.itemSpacing),
              Text(
                'Changed settings:',
                style: textTheme.labelLarge?.copyWith(
                  color: colors.onErrorContainer,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: differences
                    .map(
                      (diff) => Chip(
                        backgroundColor: colors.surface,
                        label: Text(diff),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
            SizedBox(height: a11y.sectionSpacing),
            Wrap(
              spacing: a11y.itemSpacing,
              runSpacing: 8,
              children: <Widget>[
                FilledButton.icon(
                  key: const Key('conflict_keep_local_button'),
                  onPressed: isBusy ? null : onKeepLocal,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Keep my changes'),
                ),
                OutlinedButton.icon(
                  key: const Key('conflict_use_server_button'),
                  onPressed: isBusy ? null : onUseServer,
                  icon: const Icon(Icons.cloud_download_outlined),
                  label: const Text('Use server copy'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static List<String> _diffLabels(
    UserPreferencesDraft local,
    UserPreferencesDraft remote,
  ) {
    final labels = <String>[];
    if (local.preferredLanguage != remote.preferredLanguage) {
      labels.add(
        'Language: ${local.preferredLanguage} vs ${remote.preferredLanguage}',
      );
    }
    if (local.voiceLocale != remote.voiceLocale) {
      labels.add(
        'Voice: ${local.voiceLocale ?? 'default'} vs ${remote.voiceLocale ?? 'default'}',
      );
    }
    if (local.textScale != remote.textScale) {
      labels.add(
        'Text size: ${local.textScale.toStringAsFixed(1)}× vs ${remote.textScale.toStringAsFixed(1)}×',
      );
    }
    if (local.highContrast != remote.highContrast) {
      labels.add(
        'High contrast: ${local.highContrast ? 'on' : 'off'} vs ${remote.highContrast ? 'on' : 'off'}',
      );
    }
    if (local.reduceMotion != remote.reduceMotion) {
      labels.add(
        'Reduce motion: ${local.reduceMotion ? 'on' : 'off'} vs ${remote.reduceMotion ? 'on' : 'off'}',
      );
    }
    if (local.sensoryFriendlyMode != remote.sensoryFriendlyMode) {
      labels.add(
        'Sensory mode: ${local.sensoryFriendlyMode ? 'on' : 'off'} vs ${remote.sensoryFriendlyMode ? 'on' : 'off'}',
      );
    }
    if (local.simplifiedLayout != remote.simplifiedLayout) {
      labels.add(
        'Simplified layout: ${local.simplifiedLayout ? 'on' : 'off'} vs ${remote.simplifiedLayout ? 'on' : 'off'}',
      );
    }
    if (local.captionsEnabled != remote.captionsEnabled) {
      labels.add(
        'Captions: ${local.captionsEnabled ? 'on' : 'off'} vs ${remote.captionsEnabled ? 'on' : 'off'}',
      );
    }
    if (local.audioAlertsEnabled != remote.audioAlertsEnabled) {
      labels.add(
        'Audio alerts: ${local.audioAlertsEnabled ? 'on' : 'off'} vs ${remote.audioAlertsEnabled ? 'on' : 'off'}',
      );
    }
    if (local.hapticAlertsEnabled != remote.hapticAlertsEnabled) {
      labels.add(
        'Haptic alerts: ${local.hapticAlertsEnabled ? 'on' : 'off'} vs ${remote.hapticAlertsEnabled ? 'on' : 'off'}',
      );
    }
    if (local.visualAlertsEnabled != remote.visualAlertsEnabled) {
      labels.add(
        'Visual alerts: ${local.visualAlertsEnabled ? 'on' : 'off'} vs ${remote.visualAlertsEnabled ? 'on' : 'off'}',
      );
    }
    return labels;
  }
}
