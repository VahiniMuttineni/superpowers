import 'dart:async';

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../app/theme/accessibility_theme_extension.dart';
import '../core/models/assistance_profile.dart';
import '../core/services/speech_coordinator.dart';
import '../shared/widgets/samanvaya_logo.dart';

/// Accessible onboarding screen allowing users to choose among the three
/// SAMANVAYA assistance profiles without requiring email or OTP sign-in.
class AssistanceProfileSelectionScreen extends StatefulWidget {
  const AssistanceProfileSelectionScreen({
    super.key,
    required this.onContinue,
    this.initialSelection,
    this.onBack,
    this.speechCoordinator,
    this.isSubmitting = false,
    this.authErrorMessage,
    this.onRetryAuth,
    this.onContinueLocalOnly,
  });

  final FutureOr<void> Function(AssistanceProfile profile) onContinue;
  final AssistanceProfile? initialSelection;
  final VoidCallback? onBack;
  final SpeechCoordinator? speechCoordinator;

  /// When `true`, displays an accessible loading state and prevents duplicate
  /// taps while establishing a Serverpod session.
  final bool isSubmitting;

  /// Optional accessible error message shown when automatic session creation
  /// fails or is rate-limited.
  final String? authErrorMessage;

  /// Retries establishing a server session for the selected profile.
  final VoidCallback? onRetryAuth;

  /// Allows entering the dashboard with local-only accessibility features
  /// without falsely claiming server authentication succeeded.
  final VoidCallback? onContinueLocalOnly;

  @override
  State<AssistanceProfileSelectionScreen> createState() =>
      _AssistanceProfileSelectionScreenState();
}

class _AssistanceProfileSelectionScreenState
    extends State<AssistanceProfileSelectionScreen> {
  AssistanceProfile? _selected;
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelection;
  }

  @override
  void dispose() {
    final coordinator = widget.speechCoordinator;
    if (coordinator != null) {
      unawaited(coordinator.stopForOwner(SpeechOwner.system));
    }
    super.dispose();
  }

  Future<void> _readOptionsAloud() async {
    final coordinator = widget.speechCoordinator;
    if (coordinator == null) {
      return;
    }
    setState(() => _isSpeaking = true);
    final summary = StringBuffer(
      'Choose your SAMANVAYA accessibility profile. ',
    );
    for (var i = 0; i < AssistanceProfile.values.length; i++) {
      summary.write(
        'Option ${i + 1}: ${AssistanceProfile.values[i].spokenSummary} ',
      );
    }
    summary.write('Select a card, then activate Continue.');
    await coordinator.speak(
      SpeechRequest(
        owner: SpeechOwner.system,
        priority: SpeechPriority.explicit,
        interrupt: true,
        text: summary.toString(),
      ),
    );
    if (mounted) {
      setState(() => _isSpeaking = false);
    }
  }

  Future<void> _stopSpeech() async {
    await widget.speechCoordinator?.stopForOwner(SpeechOwner.system);
    if (mounted) {
      setState(() => _isSpeaking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isHighContrast = a11y.highContrast;

    final pageBg = isHighContrast
        ? colors.surface
        : SamanvayaBrandPalette.cream;

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: pageBg,
        leading: widget.onBack != null
            ? IconButton(
                tooltip: 'Back to welcome',
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        title: const SamanvayaWordmark(logoSize: 30),
        centerTitle: false,
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? 40 : 20,
                vertical: 20,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Semantics(
                        header: true,
                        child: Text(
                          'Choose your accessibility profile',
                          style: textTheme.headlineMedium?.copyWith(
                            color: isHighContrast
                                ? colors.onSurface
                                : SamanvayaBrandPalette.espresso,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Choose the assistance that best suits your needs. '
                        'Your workspace will display tools designed for your '
                        'selected profile. You can switch profiles anytime in '
                        'settings.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: isHighContrast
                              ? colors.onSurface
                              : SamanvayaBrandPalette.mutedInk,
                        ),
                      ),
                      if (widget.speechCoordinator != null) ...<Widget>[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          children: <Widget>[
                            if (_isSpeaking)
                              OutlinedButton.icon(
                                key: const Key('profile_stop_guidance_button'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(150, 48),
                                  backgroundColor: isHighContrast
                                      ? colors.surface
                                      : SamanvayaBrandPalette.ivory,
                                  foregroundColor: isHighContrast
                                      ? colors.onSurface
                                      : SamanvayaBrandPalette.forest,
                                  side: BorderSide(
                                    color: isHighContrast
                                        ? colors.onSurface
                                        : SamanvayaBrandPalette.forest,
                                    width: 1.5,
                                  ),
                                ),
                                onPressed: _stopSpeech,
                                icon: const Icon(Icons.stop_circle_outlined),
                                label: const Text('Stop guidance'),
                              )
                            else
                              OutlinedButton.icon(
                                key: const Key('profile_read_guidance_button'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(180, 48),
                                  backgroundColor: isHighContrast
                                      ? colors.surface
                                      : SamanvayaBrandPalette.ivory,
                                  foregroundColor: isHighContrast
                                      ? colors.onSurface
                                      : SamanvayaBrandPalette.espresso,
                                  side: BorderSide(
                                    color: isHighContrast
                                        ? colors.onSurface
                                        : SamanvayaBrandPalette.sage,
                                    width: isHighContrast ? 2 : 1.25,
                                  ),
                                ),
                                onPressed: _readOptionsAloud,
                                icon: const Icon(Icons.volume_up_outlined),
                                label: const Text('Listen to options'),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (isWide)
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              for (
                                var i = 0;
                                i < AssistanceProfile.values.length;
                                i++
                              ) ...<Widget>[
                                if (i > 0) const SizedBox(width: 16),
                                Expanded(
                                  child: _ProfileChoiceCard(
                                    profile: AssistanceProfile.values[i],
                                    selected:
                                        _selected ==
                                        AssistanceProfile.values[i],
                                    onSelect: () => setState(
                                      () => _selected =
                                          AssistanceProfile.values[i],
                                    ),
                                    isHighContrast: isHighContrast,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        )
                      else
                        Column(
                          children: <Widget>[
                            for (final profile
                                in AssistanceProfile.values) ...<Widget>[
                              _ProfileChoiceCard(
                                profile: profile,
                                selected: _selected == profile,
                                onSelect: () =>
                                    setState(() => _selected = profile),
                                isHighContrast: isHighContrast,
                              ),
                              const SizedBox(height: 14),
                            ],
                          ],
                        ),
                      const SizedBox(height: 28),
                      if (widget.authErrorMessage != null &&
                          !widget.isSubmitting) ...<Widget>[
                        Semantics(
                          liveRegion: true,
                          container: true,
                          child: Container(
                            key: const Key('profile_auth_error_banner'),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isHighContrast
                                  ? colors.surface
                                  : colors.errorContainer,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: colors.error,
                                width: isHighContrast ? 2 : 1.2,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Icon(
                                      Icons.wifi_off_outlined,
                                      color: isHighContrast
                                          ? colors.onSurface
                                          : colors.onErrorContainer,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        widget.authErrorMessage!,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: isHighContrast
                                              ? colors.onSurface
                                              : colors.onErrorContainer,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: <Widget>[
                                    if (widget.onRetryAuth != null)
                                      FilledButton.icon(
                                        key: const Key(
                                          'profile_retry_auth_button',
                                        ),
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(130, 48),
                                          backgroundColor: colors.error,
                                          foregroundColor: colors.onError,
                                        ),
                                        onPressed: widget.onRetryAuth,
                                        icon: const Icon(Icons.refresh),
                                        label: const Text('Retry'),
                                      ),
                                    if (widget.onContinueLocalOnly != null)
                                      OutlinedButton.icon(
                                        key: const Key(
                                          'profile_local_only_button',
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: const Size(210, 48),
                                          foregroundColor: isHighContrast
                                              ? colors.onSurface
                                              : colors.onErrorContainer,
                                          side: BorderSide(
                                            color: isHighContrast
                                                ? colors.onSurface
                                                : colors.error,
                                          ),
                                        ),
                                        onPressed: widget.onContinueLocalOnly,
                                        icon: const Icon(
                                          Icons.offline_pin_outlined,
                                        ),
                                        label: const Text(
                                          'Continue with local-only tools',
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Semantics(
                            liveRegion: widget.isSubmitting,
                            child: Text(
                              widget.isSubmitting
                                  ? 'Setting up your secure session...'
                                  : (_selected != null
                                        ? 'Selected: ${_selected!.title}'
                                        : 'Select one profile above to continue.'),
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: isHighContrast
                                    ? colors.onSurface
                                    : SamanvayaBrandPalette.espresso,
                              ),
                            ),
                          ),
                          FilledButton.icon(
                            key: const Key('profile_continue_button'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(200, 52),
                              backgroundColor: isHighContrast
                                  ? colors.primary
                                  : SamanvayaBrandPalette.forest,
                              foregroundColor: isHighContrast
                                  ? colors.onPrimary
                                  : SamanvayaBrandPalette.cream,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed:
                                (_selected != null && !widget.isSubmitting)
                                ? () => widget.onContinue(_selected!)
                                : null,
                            icon: widget.isSubmitting
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: isHighContrast
                                          ? colors.onPrimary
                                          : SamanvayaBrandPalette.cream,
                                    ),
                                  )
                                : const Icon(Icons.arrow_forward),
                            label: Text(
                              widget.isSubmitting
                                  ? 'Connecting...'
                                  : 'Continue',
                            ),
                          ),
                        ],
                      ),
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
}

class _ProfileChoiceCard extends StatelessWidget {
  const _ProfileChoiceCard({
    required this.profile,
    required this.selected,
    required this.onSelect,
    required this.isHighContrast,
  });

  final AssistanceProfile profile;
  final bool selected;
  final VoidCallback onSelect;
  final bool isHighContrast;

  IconData get _icon => switch (profile) {
    AssistanceProfile.visual => Icons.visibility_outlined,
    AssistanceProfile.hearing => Icons.hearing_outlined,
    AssistanceProfile.speech => Icons.chat_bubble_outline,
  };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final cardBg = selected
        ? (isHighContrast
              ? colors.primaryContainer
              : SamanvayaBrandPalette.sageSoft)
        : (isHighContrast ? colors.surface : SamanvayaBrandPalette.ivory);
    final borderColor = selected
        ? (isHighContrast ? colors.onSurface : SamanvayaBrandPalette.forest)
        : (isHighContrast ? colors.onSurface : SamanvayaBrandPalette.border);

    return Semantics(
      key: Key('profile_card_${profile.name}'),
      button: true,
      selected: selected,
      label:
          '${profile.spokenSummary} ${selected ? "Selected." : "Not selected."}',
      child: Material(
        color: cardBg,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: borderColor,
            width: selected ? 2.6 : (isHighContrast ? 2 : 1.1),
          ),
        ),
        child: InkWell(
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: selected
                            ? (isHighContrast
                                  ? colors.primary
                                  : SamanvayaBrandPalette.forest)
                            : SamanvayaBrandPalette.cream,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderColor),
                      ),
                      child: Icon(
                        _icon,
                        size: 24,
                        color: selected
                            ? (isHighContrast
                                  ? colors.onPrimary
                                  : SamanvayaBrandPalette.cream)
                            : SamanvayaBrandPalette.forest,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? (isHighContrast
                                  ? colors.primary
                                  : SamanvayaBrandPalette.forest)
                            : (isHighContrast
                                  ? colors.surface
                                  : SamanvayaBrandPalette.ivory),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: selected
                              ? (isHighContrast
                                    ? colors.onSurface
                                    : SamanvayaBrandPalette.forest)
                              : (isHighContrast
                                    ? colors.onSurface
                                    : SamanvayaBrandPalette.border),
                          width: isHighContrast ? 2 : 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            selected
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            size: 16,
                            color: selected
                                ? (isHighContrast
                                      ? colors.onPrimary
                                      : SamanvayaBrandPalette.ivory)
                                : (isHighContrast
                                      ? colors.onSurface
                                      : SamanvayaBrandPalette.sage),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            selected ? 'Selected' : 'Select',
                            style: textTheme.labelSmall?.copyWith(
                              color: selected
                                  ? (isHighContrast
                                        ? colors.onPrimary
                                        : SamanvayaBrandPalette.ivory)
                                  : (isHighContrast
                                        ? colors.onSurface
                                        : SamanvayaBrandPalette.espresso),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  profile.title,
                  style: textTheme.titleLarge?.copyWith(
                    color: isHighContrast
                        ? colors.onSurface
                        : SamanvayaBrandPalette.espresso,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  profile.subtitle,
                  style: textTheme.bodyMedium?.copyWith(
                    color: isHighContrast
                        ? colors.onSurface
                        : SamanvayaBrandPalette.mutedInk,
                  ),
                ),
                const SizedBox(height: 16),
                for (final item in profile.prioritizedCapabilities)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Icon(
                          Icons.check,
                          size: 16,
                          color: isHighContrast
                              ? colors.onSurface
                              : SamanvayaBrandPalette.forest,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item,
                            style: textTheme.bodySmall?.copyWith(
                              color: isHighContrast
                                  ? colors.onSurface
                                  : SamanvayaBrandPalette.espresso,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
