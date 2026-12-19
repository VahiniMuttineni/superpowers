// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../app/theme/accessibility_theme_extension.dart';
import '../core/models/assistance_profile.dart';
import '../shared/widgets/samanvaya_logo.dart';

/// Premium responsive editorial landing page for SAMANVAYA.
///
/// Follows the cream, ivory, sage, and forest-green palette with full
/// screen-reader semantics, keyboard focus traversal, high contrast,
/// large text scaling, and reduced-motion compliance.
class SamanvayaLandingScreen extends StatelessWidget {
  const SamanvayaLandingScreen({
    super.key,
    required this.onGetStarted,
    this.onSignInRequested,
  });

  final VoidCallback onGetStarted;
  final VoidCallback? onSignInRequested;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isHighContrast = a11y.highContrast;

    final pageBg = isHighContrast
        ? colors.surface
        : SamanvayaBrandPalette.cream;
    final cardBg = isHighContrast
        ? colors.surface
        : SamanvayaBrandPalette.ivory;
    final borderColor = isHighContrast
        ? colors.onSurface
        : SamanvayaBrandPalette.border;
    final heroBg = isHighContrast
        ? colors.primary
        : SamanvayaBrandPalette.forest;
    final heroFg = isHighContrast
        ? colors.onPrimary
        : SamanvayaBrandPalette.cream;
    final heroMuted = isHighContrast
        ? colors.onPrimary
        : SamanvayaBrandPalette.cream.withValues(alpha: 0.84);

    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 820;
            final horizontalPad = isWide ? 40.0 : 20.0;

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPad,
                vertical: 24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // Top header bar
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          const SamanvayaWordmark(logoSize: 40),
                          if (onSignInRequested != null)
                            OutlinedButton.icon(
                              key: const Key('landing_sign_in_button'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(120, 48),
                                foregroundColor: isHighContrast
                                    ? colors.onSurface
                                    : SamanvayaBrandPalette.forest,
                                side: BorderSide(
                                  color: borderColor,
                                  width: isHighContrast ? 2 : 1.2,
                                ),
                              ),
                              onPressed: onSignInRequested,
                              icon: const Icon(Icons.login, size: 18),
                              label: const Text('Optional sign in'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 28),

                      // Editorial hero panel
                      Container(
                        padding: EdgeInsets.all(isWide ? 44 : 26),
                        decoration: BoxDecoration(
                          color: heroBg,
                          borderRadius: BorderRadius.circular(24),
                          border: isHighContrast
                              ? Border.all(color: colors.onSurface, width: 2)
                              : null,
                        ),
                        child: isWide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: <Widget>[
                                  Expanded(
                                    flex: 6,
                                    child: _buildHeroCopy(
                                      textTheme: textTheme,
                                      heroFg: heroFg,
                                      heroMuted: heroMuted,
                                      isHighContrast: isHighContrast,
                                      colors: colors,
                                    ),
                                  ),
                                  const SizedBox(width: 36),
                                  Expanded(
                                    flex: 4,
                                    child: _InclusiveIllustration(
                                      inverted: true,
                                      isHighContrast: isHighContrast,
                                    ),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Center(
                                    child: _InclusiveIllustration(
                                      inverted: true,
                                      isHighContrast: isHighContrast,
                                      compact: true,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  _buildHeroCopy(
                                    textTheme: textTheme,
                                    heroFg: heroFg,
                                    heroMuted: heroMuted,
                                    isHighContrast: isHighContrast,
                                    colors: colors,
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 36),

                      // Capabilities overview header
                      Semantics(
                        header: true,
                        child: Text(
                          'THREE INCLUSIVE EXPERIENCES',
                          style: textTheme.labelSmall?.copyWith(
                            color: isHighContrast
                                ? colors.onSurface
                                : SamanvayaBrandPalette.sage,
                            letterSpacing: 1.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Designed around how you perceive, move, and communicate.',
                        style: textTheme.headlineSmall?.copyWith(
                          color: isHighContrast
                              ? colors.onSurface
                              : SamanvayaBrandPalette.espresso,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Three pillar overview cards
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            for (
                              var i = 0;
                              i < AssistanceProfile.values.length;
                              i++
                            ) ...<Widget>[
                              if (i > 0) const SizedBox(width: 16),
                              Expanded(
                                child: _CapabilityOverviewCard(
                                  profile: AssistanceProfile.values[i],
                                  cardBg: cardBg,
                                  borderColor: borderColor,
                                  isHighContrast: isHighContrast,
                                ),
                              ),
                            ],
                          ],
                        )
                      else
                        Column(
                          children: <Widget>[
                            for (final profile
                                in AssistanceProfile.values) ...<Widget>[
                              _CapabilityOverviewCard(
                                profile: profile,
                                cardBg: cardBg,
                                borderColor: borderColor,
                                isHighContrast: isHighContrast,
                              ),
                              const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      const SizedBox(height: 28),

                      // Privacy & assistive guidance note
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: isHighContrast
                              ? colors.surface
                              : SamanvayaBrandPalette.sageSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: borderColor,
                            width: isHighContrast ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.shield_outlined,
                              color: isHighContrast
                                  ? colors.onSurface
                                  : SamanvayaBrandPalette.forest,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Your profile choice stays strictly on this device. '
                                'No email or OTP is required to explore SAMANVAYA. '
                                'Assistive features complement—and do not replace—'
                                'mobility aids or professional support.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: isHighContrast
                                      ? colors.onSurface
                                      : SamanvayaBrandPalette.espresso,
                                  height: 1.45,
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
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeroCopy({
    required TextTheme textTheme,
    required Color heroFg,
    required Color heroMuted,
    required bool isHighContrast,
    required ColorScheme colors,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: heroFg.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: heroFg.withValues(alpha: 0.3)),
          ),
          child: Text(
            'INCLUSIVE ACCESSIBILITY PLATFORM',
            style: textTheme.labelSmall?.copyWith(
              color: heroFg,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: Text(
            'A world without barriers.',
            style: textTheme.displaySmall?.copyWith(
              color: heroFg,
              fontWeight: FontWeight.w700,
              height: 1.12,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Different abilities. Equal possibilities.',
          style: textTheme.titleMedium?.copyWith(
            color: heroMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Choose a personalized starting experience for visual assistance, '
          'hearing assistance, or speech communication—with full access to '
          'every SAMANVAYA module.',
          style: textTheme.bodyMedium?.copyWith(
            color: heroMuted,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            FilledButton.icon(
              key: const Key('landing_get_started_button'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(188, 52),
                backgroundColor: isHighContrast
                    ? colors.onPrimary
                    : SamanvayaBrandPalette.cream,
                foregroundColor: isHighContrast
                    ? colors.primary
                    : SamanvayaBrandPalette.forestDeep,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: onGetStarted,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Get Started'),
            ),
          ],
        ),
      ],
    );
  }
}

class _InclusiveIllustration extends StatelessWidget {
  const _InclusiveIllustration({
    required this.inverted,
    required this.isHighContrast,
    this.compact = false,
  });

  final bool inverted;
  final bool isHighContrast;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final size = compact ? 156.0 : 220.0;
    return Semantics(
      label:
          'Inclusive illustration connecting visual, hearing, and speech assistance',
      image: true,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(compact ? 18 : 24),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: SamanvayaBrandPalette.cream.withValues(
            alpha: isHighContrast ? 0.16 : 0.08,
          ),
          border: Border.all(
            color: SamanvayaBrandPalette.cream.withValues(
              alpha: isHighContrast ? 0.9 : 0.24,
            ),
            width: isHighContrast ? 2 : 1.2,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            SamanvayaLogo(size: compact ? 88 : 124, inverted: inverted),
            Positioned(
              top: 2,
              child: _IllustrationChip(icon: Icons.visibility_outlined),
            ),
            Positioned(
              bottom: 10,
              left: 6,
              child: _IllustrationChip(icon: Icons.hearing_outlined),
            ),
            Positioned(
              bottom: 10,
              right: 6,
              child: _IllustrationChip(icon: Icons.record_voice_over_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

class _IllustrationChip extends StatelessWidget {
  const _IllustrationChip({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: SamanvayaBrandPalette.cream,
          border: Border.all(color: SamanvayaBrandPalette.sageLight),
        ),
        child: Icon(icon, size: 18, color: SamanvayaBrandPalette.forest),
      ),
    );
  }
}

class _CapabilityOverviewCard extends StatelessWidget {
  const _CapabilityOverviewCard({
    required this.profile,
    required this.cardBg,
    required this.borderColor,
    required this.isHighContrast,
  });

  final AssistanceProfile profile;
  final Color cardBg;
  final Color borderColor;
  final bool isHighContrast;

  IconData get _icon => switch (profile) {
    AssistanceProfile.visual => Icons.visibility_outlined,
    AssistanceProfile.hearing => Icons.hearing_outlined,
    AssistanceProfile.speech => Icons.chat_bubble_outline,
  };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: borderColor,
          width: isHighContrast ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isHighContrast
                  ? colors.surface
                  : SamanvayaBrandPalette.sageSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Icon(
              _icon,
              color: isHighContrast
                  ? colors.onSurface
                  : SamanvayaBrandPalette.forest,
              size: 22,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            profile.title,
            style: textTheme.titleMedium?.copyWith(
              color: isHighContrast
                  ? colors.onSurface
                  : SamanvayaBrandPalette.espresso,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            profile.subtitle,
            style: textTheme.bodySmall?.copyWith(
              color: isHighContrast
                  ? colors.onSurface
                  : SamanvayaBrandPalette.mutedInk,
            ),
          ),
          const SizedBox(height: 12),
          for (final item in profile.prioritizedCapabilities.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: isHighContrast
                        ? colors.onSurface
                        : SamanvayaBrandPalette.sage,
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
    );
  }
}
