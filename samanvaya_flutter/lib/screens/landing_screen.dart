import 'dart:math' as math;

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../app/theme/accessibility_theme_extension.dart';
import '../shared/widgets/samanvaya_logo.dart';

/// Editorial website-style landing palette matching the calm, neutral
/// Tripmind-inspired composition (~80–85% warm light background with restrained
/// forest-green and sage accents).
abstract final class _LandingPalette {
  static const Color bg = Color(0xFFF7F4EA);
  static const Color warmWhite = Color(0xFFFCFBF7);
  static const Color heading = Color(0xFF252D27);
  static const Color body = Color(0xFF62665E);
  static const Color forest = Color(0xFF224234);
  static const Color sage = Color(0xFF52765E);
  static const Color border = Color(0xFFDDDCD2);
  static const Color softBand = Color(0xFFE8EDE5);
}

/// Editorial landing page for SAMANVAYA inspired by the minimal centered
/// website composition: full-width warm ivory canvas, refined header, centered
/// large-display hero with dual pill CTAs, wide cinematic landscape photograph
/// visible inside the first desktop viewport, thin-divided capability list,
/// three-step workflow, accessibility/privacy overview, and restrained footer.
class SamanvayaLandingScreen extends StatefulWidget {
  const SamanvayaLandingScreen({
    super.key,
    required this.onGetStarted,
    this.onSignInRequested,
  });

  /// Navigates into the three-profile accessibility selection screen.
  final VoidCallback onGetStarted;

  /// Optional legacy hook kept solely for backward-compatible tests/callers.
  /// Never displayed automatically during normal OTP-free onboarding.
  final VoidCallback? onSignInRequested;

  @override
  State<SamanvayaLandingScreen> createState() => _SamanvayaLandingScreenState();
}

class _SamanvayaLandingScreenState extends State<SamanvayaLandingScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _aboutKey = GlobalKey();
  final GlobalKey _featuresKey = GlobalKey();
  final GlobalKey _howItWorksKey = GlobalKey();
  final GlobalKey _accessibilityKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSection(GlobalKey key, {required bool reduceMotion}) {
    final targetContext = key.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
      alignment: 0.04,
    );
  }

  void _openMobileNavMenu(BuildContext context, {required bool reduceMotion}) {
    final a11y = AccessibilityThemeExtension.of(context);
    final isHighContrast = a11y.highContrast;
    final colors = Theme.of(context).colorScheme;
    final textColor = isHighContrast
        ? colors.onSurface
        : _LandingPalette.heading;
    final bgColor = isHighContrast ? colors.surface : _LandingPalette.warmWhite;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: bgColor,
      showDragHandle: true,
      builder: (sheetContext) {
        Widget item(String label, GlobalKey key) => ListTile(
          title: Text(
            label,
            style: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          trailing: Icon(
            Icons.arrow_forward_rounded,
            size: 18,
            color: textColor,
          ),
          minTileHeight: 52,
          onTap: () {
            Navigator.of(sheetContext).pop();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _scrollToSection(key, reduceMotion: reduceMotion);
              }
            });
          },
        );

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                item('About', _aboutKey),
                item('Features', _featuresKey),
                item('How It Works', _howItWorksKey),
                item('Accessibility', _accessibilityKey),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _PrimaryPillButton(
                    label: 'Get Started',
                    showArrow: true,
                    isHighContrast: isHighContrast,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      widget.onGetStarted();
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isHighContrast = a11y.highContrast;
    final reduceMotion =
        a11y.reduceMotion ||
        (MediaQuery.maybeOf(context)?.disableAnimations ?? false);

    final pageBg = isHighContrast ? colors.surface : _LandingPalette.bg;
    final warmWhite = isHighContrast
        ? colors.surface
        : _LandingPalette.warmWhite;
    final headingColor = isHighContrast
        ? colors.onSurface
        : _LandingPalette.heading;
    final bodyColor = isHighContrast ? colors.onSurface : _LandingPalette.body;
    final accentColor = isHighContrast
        ? colors.onSurface
        : _LandingPalette.sage;
    final borderColor = isHighContrast
        ? colors.onSurface
        : _LandingPalette.border;
    final softBand = isHighContrast
        ? colors.surfaceContainerLow
        : _LandingPalette.softBand;

    return Scaffold(
      backgroundColor: pageBg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final effectiveTextScale =
              MediaQuery.textScalerOf(context).scale(14) / 14;
          final isDesktopNav =
              (width >= 960 && effectiveTextScale <= 1.1) ||
              (width >= 1360 && effectiveTextScale <= 1.3);
          final isWide = width >= 860;
          final isCompact = width < 600;
          final sidePad = isWide
              ? math.min(64.0, width * 0.05)
              : (isCompact ? 20.0 : 32.0);
          final heroHeadlineSize = width >= 1400
              ? 74.0
              : (width >= 1100
                    ? 66.0
                    : (width >= 820 ? 54.0 : (width >= 480 ? 42.0 : 34.0)));

          return Column(
            children: <Widget>[
              // 1. Minimal full-width navigation header (~76px).
              _EditorialHeader(
                sidePad: sidePad,
                isDesktopNav: isDesktopNav,
                isHighContrast: isHighContrast,
                bgColor: pageBg,
                borderColor: borderColor,
                headingColor: headingColor,
                bodyColor: bodyColor,
                onAbout: () =>
                    _scrollToSection(_aboutKey, reduceMotion: reduceMotion),
                onFeatures: () =>
                    _scrollToSection(_featuresKey, reduceMotion: reduceMotion),
                onHowItWorks: () => _scrollToSection(
                  _howItWorksKey,
                  reduceMotion: reduceMotion,
                ),
                onAccessibility: () => _scrollToSection(
                  _accessibilityKey,
                  reduceMotion: reduceMotion,
                ),
                onOpenMenu: () =>
                    _openMobileNavMenu(context, reduceMotion: reduceMotion),
                onGetStarted: widget.onGetStarted,
                onSignInRequested: widget.onSignInRequested,
              ),

              // 2. Scrollable full-viewport website canvas.
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      // Centered Editorial Hero (no green container, no 2-column split).
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          isWide ? 44 : 32,
                          sidePad,
                          isWide ? 36 : 28,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 960),
                            child: Column(
                              children: <Widget>[
                                Text(
                                  'INTELLIGENT ACCESSIBILITY. HUMAN CONNECTION.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: accentColor,
                                    fontSize: isCompact ? 11 : 12,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: isCompact ? 1.5 : 2.1,
                                  ),
                                ),
                                SizedBox(height: isWide ? 20 : 16),
                                Semantics(
                                  header: true,
                                  child: Text(
                                    'A World Without Barriers.\nA Future for Everyone.',
                                    textAlign: TextAlign.center,
                                    style: textTheme.displayLarge?.copyWith(
                                      color: headingColor,
                                      fontSize: heroHeadlineSize,
                                      fontWeight: FontWeight.w700,
                                      height: 1.06,
                                      letterSpacing: isCompact ? -0.9 : -2.0,
                                    ),
                                  ),
                                ),
                                SizedBox(height: isWide ? 20 : 16),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 620,
                                  ),
                                  child: Text(
                                    'Empowering different abilities through intelligent '
                                    'assistance, meaningful communication and everyday '
                                    'independence.',
                                    textAlign: TextAlign.center,
                                    style: textTheme.titleMedium?.copyWith(
                                      color: bodyColor,
                                      fontSize: isCompact ? 15.5 : 18,
                                      fontWeight: FontWeight.w400,
                                      height: 1.55,
                                    ),
                                  ),
                                ),
                                SizedBox(height: isWide ? 28 : 22),
                                Wrap(
                                  spacing: 14,
                                  runSpacing: 12,
                                  alignment: WrapAlignment.center,
                                  children: <Widget>[
                                    _PrimaryPillButton(
                                      key: const Key(
                                        'landing_get_started_button',
                                      ),
                                      label: 'Get Started',
                                      showArrow: true,
                                      isHighContrast: isHighContrast,
                                      onPressed: widget.onGetStarted,
                                    ),
                                    _SecondaryPillButton(
                                      key: const Key(
                                        'landing_explore_features_button',
                                      ),
                                      label: 'Explore Features',
                                      warmWhite: warmWhite,
                                      headingColor: headingColor,
                                      borderColor: borderColor,
                                      isHighContrast: isHighContrast,
                                      onPressed: () => _scrollToSection(
                                        _featuresKey,
                                        reduceMotion: reduceMotion,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Subtle hairline separating the centered editorial hero from Features.
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: sidePad),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1180),
                            child: Divider(
                              height: 1,
                              thickness: isHighContrast ? 2 : 1,
                              color: borderColor,
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: isWide ? 56 : 40),

                      // 4. Features section — clean editorial rows with hairline dividers.
                      Container(
                        key: _featuresKey,
                        padding: EdgeInsets.symmetric(
                          horizontal: sidePad,
                          vertical: isWide ? 24 : 16,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1180),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'DESIGNED AROUND YOU',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: accentColor,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.9,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Semantics(
                                  header: true,
                                  child: Text(
                                    'Different abilities. Equal possibilities.',
                                    style: textTheme.headlineLarge?.copyWith(
                                      color: headingColor,
                                      fontSize: isCompact ? 28 : 40,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.9,
                                      height: 1.15,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 36),
                                Divider(color: borderColor, height: 1),
                                if (isWide) ...<Widget>[
                                  IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        Expanded(
                                          child: _FeatureRow(
                                            item: _features[0],
                                            headingColor: headingColor,
                                            bodyColor: bodyColor,
                                            accentColor: accentColor,
                                            rightPadding: 36,
                                          ),
                                        ),
                                        VerticalDivider(
                                          color: borderColor,
                                          width: 1,
                                        ),
                                        Expanded(
                                          child: _FeatureRow(
                                            item: _features[1],
                                            headingColor: headingColor,
                                            bodyColor: bodyColor,
                                            accentColor: accentColor,
                                            leftPadding: 36,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Divider(color: borderColor, height: 1),
                                  IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        Expanded(
                                          child: _FeatureRow(
                                            item: _features[2],
                                            headingColor: headingColor,
                                            bodyColor: bodyColor,
                                            accentColor: accentColor,
                                            rightPadding: 36,
                                          ),
                                        ),
                                        VerticalDivider(
                                          color: borderColor,
                                          width: 1,
                                        ),
                                        Expanded(
                                          child: _FeatureRow(
                                            item: _features[3],
                                            headingColor: headingColor,
                                            bodyColor: bodyColor,
                                            accentColor: accentColor,
                                            leftPadding: 36,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Divider(color: borderColor, height: 1),
                                ] else
                                  for (final item in _features) ...<Widget>[
                                    _FeatureRow(
                                      item: item,
                                      headingColor: headingColor,
                                      bodyColor: bodyColor,
                                      accentColor: accentColor,
                                    ),
                                    Divider(color: borderColor, height: 1),
                                  ],
                              ],
                            ),
                          ),
                        ),
                      ),

                      SizedBox(height: isWide ? 84 : 56),

                      // 5. How It Works — calm soft green section band.
                      Container(
                        key: _howItWorksKey,
                        width: double.infinity,
                        color: softBand,
                        padding: EdgeInsets.symmetric(
                          horizontal: sidePad,
                          vertical: isWide ? 76 : 52,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1180),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'HOW IT WORKS',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: accentColor,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.9,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Semantics(
                                  header: true,
                                  child: Text(
                                    'A calm, personalized start in three steps.',
                                    style: textTheme.headlineMedium?.copyWith(
                                      color: headingColor,
                                      fontSize: isCompact ? 26 : 36,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.7,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 680,
                                  ),
                                  child: Text(
                                    'Choose Visual, Hearing, or Speech Assistance to '
                                    'open a focused workspace tailored to your needs. '
                                    'You can switch profiles anytime in settings without '
                                    'losing saved preferences or phrases.',
                                    style: textTheme.bodyLarge?.copyWith(
                                      color: bodyColor,
                                      height: 1.55,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 40),
                                if (isWide)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      for (
                                        var i = 0;
                                        i < _steps.length;
                                        i++
                                      ) ...<Widget>[
                                        if (i > 0) const SizedBox(width: 32),
                                        Expanded(
                                          child: _StepColumn(
                                            step: _steps[i],
                                            headingColor: headingColor,
                                            bodyColor: bodyColor,
                                            accentColor: accentColor,
                                            borderColor: borderColor,
                                          ),
                                        ),
                                      ],
                                    ],
                                  )
                                else
                                  Column(
                                    children: <Widget>[
                                      for (
                                        var i = 0;
                                        i < _steps.length;
                                        i++
                                      ) ...<Widget>[
                                        if (i > 0) const SizedBox(height: 24),
                                        _StepColumn(
                                          step: _steps[i],
                                          headingColor: headingColor,
                                          bodyColor: bodyColor,
                                          accentColor: accentColor,
                                          borderColor: borderColor,
                                        ),
                                      ],
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // 6. About & Accessibility commitments.
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: sidePad,
                          vertical: isWide ? 80 : 52,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1180),
                            child: isWide
                                ? Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Expanded(
                                        child: _EditorialNote(
                                          key: _aboutKey,
                                          eyebrow: 'ABOUT SAMANVAYA',
                                          title:
                                              'Privacy-respecting, OTP-free access.',
                                          body:
                                              'No email, password, or OTP is required to '
                                              'begin. Your chosen accessibility profile is '
                                              'stored strictly on your device—never in a '
                                              'remote disability database. Individual '
                                              'device sessions protect your preferences, '
                                              'phrases, and routing requests.',
                                          headingColor: headingColor,
                                          bodyColor: bodyColor,
                                          accentColor: accentColor,
                                        ),
                                      ),
                                      const SizedBox(width: 56),
                                      Expanded(
                                        child: _EditorialNote(
                                          key: _accessibilityKey,
                                          eyebrow: 'ACCESSIBILITY FIRST',
                                          title:
                                              'Built for clarity, control, and comfort.',
                                          body:
                                              'Designed with WCAG AA contrast targets, '
                                              'keyboard navigation, visible focus states, '
                                              'screen-reader semantics, reduced-motion '
                                              'honoring, high-contrast overrides, text '
                                              'scaling up to 200%, and minimum 48dp touch '
                                              'targets across mobile and desktop.',
                                          headingColor: headingColor,
                                          bodyColor: bodyColor,
                                          accentColor: accentColor,
                                        ),
                                      ),
                                    ],
                                  )
                                : Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      _EditorialNote(
                                        key: _aboutKey,
                                        eyebrow: 'ABOUT SAMANVAYA',
                                        title:
                                            'Privacy-respecting, OTP-free access.',
                                        body:
                                            'No email, password, or OTP is required to '
                                            'begin. Your chosen accessibility profile is '
                                            'stored strictly on your device—never in a '
                                            'remote disability database. Individual '
                                            'device sessions protect your preferences, '
                                            'phrases, and routing requests.',
                                        headingColor: headingColor,
                                        bodyColor: bodyColor,
                                        accentColor: accentColor,
                                      ),
                                      const SizedBox(height: 36),
                                      _EditorialNote(
                                        key: _accessibilityKey,
                                        eyebrow: 'ACCESSIBILITY FIRST',
                                        title:
                                            'Built for clarity, control, and comfort.',
                                        body:
                                            'Designed with WCAG AA contrast targets, '
                                            'keyboard navigation, visible focus states, '
                                            'screen-reader semantics, reduced-motion '
                                            'honoring, high-contrast overrides, text '
                                            'scaling up to 200%, and minimum 48dp touch '
                                            'targets across mobile and desktop.',
                                        headingColor: headingColor,
                                        bodyColor: bodyColor,
                                        accentColor: accentColor,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),

                      // 7. Restrained closing CTA band.
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          0,
                          sidePad,
                          isWide ? 72 : 48,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: Column(
                              children: <Widget>[
                                Divider(color: borderColor, height: 1),
                                const SizedBox(height: 44),
                                Semantics(
                                  header: true,
                                  child: Text(
                                    'Begin with the experience that fits you best.',
                                    textAlign: TextAlign.center,
                                    style: textTheme.headlineSmall?.copyWith(
                                      color: headingColor,
                                      fontSize: isCompact ? 22 : 28,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),
                                _PrimaryPillButton(
                                  label: 'Get Started',
                                  showArrow: true,
                                  isHighContrast: isHighContrast,
                                  onPressed: widget.onGetStarted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // 8. Simple professional footer.
                      Container(
                        decoration: BoxDecoration(
                          color: warmWhite,
                          border: Border(
                            top: BorderSide(
                              color: borderColor,
                              width: isHighContrast ? 2 : 1,
                            ),
                          ),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: sidePad,
                          vertical: 32,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1180),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Wrap(
                                  spacing: 24,
                                  runSpacing: 16,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        const SamanvayaLogo(size: 30),
                                        const SizedBox(width: 10),
                                        Flexible(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Text(
                                                'SAMANVAYA',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.titleSmall
                                                    ?.copyWith(
                                                      color: headingColor,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      letterSpacing: 1.8,
                                                    ),
                                              ),
                                              Text(
                                                'A world without barriers.',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: textTheme.labelSmall
                                                    ?.copyWith(
                                                      color: bodyColor,
                                                      letterSpacing: 0.2,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      'Privacy-first · Device-local profile · Accessible by design',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: bodyColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Divider(color: borderColor, height: 1),
                                const SizedBox(height: 14),
                                Text(
                                  'Responsible assistive-technology notice: SAMANVAYA supports '
                                  'everyday communication, awareness, and navigation, and does '
                                  'not replace mobility aids, certified interpreters, or '
                                  'professional medical or safety guidance. Preview builds label '
                                  'simulated detection, OCR, caption fallbacks, and unvalidated '
                                  'sign drafts explicitly.',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: bodyColor,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FeatureSpec {
  const _FeatureSpec({
    required this.number,
    required this.title,
    required this.description,
    required this.icon,
    this.disclosure,
  });

  final String number;
  final String title;
  final String description;
  final IconData icon;
  final String? disclosure;
}

const List<_FeatureSpec> _features = <_FeatureSpec>[
  _FeatureSpec(
    number: '01',
    title: 'Visual Assistance',
    description:
        'Object and person detection, printed-text recognition and spoken guidance.',
    icon: Icons.visibility_outlined,
    disclosure:
        'Web preview runs simulated detection and OCR; native ML runs on Android/iOS.',
  ),
  _FeatureSpec(
    number: '02',
    title: 'Hearing Assistance',
    description:
        'Live captions and text-to-sign communication using a realistic 3D avatar.',
    icon: Icons.hearing_outlined,
    disclosure:
        'Draft ISL gestures are labeled "Pending ISL Review – Not Validated".',
  ),
  _FeatureSpec(
    number: '03',
    title: 'Speech Assistance',
    description: 'AAC communication boards, quick phrases and text-to-speech.',
    icon: Icons.chat_bubble_outline,
  ),
  _FeatureSpec(
    number: '04',
    title: 'Environmental Assistance',
    description:
        'Live GPS, route planning, and weather—adapted to spoken guidance in '
        'Visual Assistance and visual turn-by-turn cues in Hearing Assistance.',
    icon: Icons.explore_outlined,
    disclosure:
        'Powered by live weather and routing APIs with wheelchair-oriented disclaimers.',
  ),
];

class _StepSpec {
  const _StepSpec({
    required this.number,
    required this.title,
    required this.description,
  });

  final String number;
  final String title;
  final String description;
}

const List<_StepSpec> _steps = <_StepSpec>[
  _StepSpec(
    number: '01',
    title: 'Choose your experience.',
    description:
        'Select Visual, Hearing, or Speech Assistance—no email or OTP required.',
  ),
  _StepSpec(
    number: '02',
    title: 'Personalize your assistance.',
    description:
        'Adjust text scale, contrast, reduced motion, sensory comfort, and alerts.',
  ),
  _StepSpec(
    number: '03',
    title: 'Use a focused workspace.',
    description:
        'Open only the tools designed for your profile, and switch anytime '
        'without losing saved preferences or phrases.',
  ),
];

class _EditorialHeader extends StatelessWidget {
  const _EditorialHeader({
    required this.sidePad,
    required this.isDesktopNav,
    required this.isHighContrast,
    required this.bgColor,
    required this.borderColor,
    required this.headingColor,
    required this.bodyColor,
    required this.onAbout,
    required this.onFeatures,
    required this.onHowItWorks,
    required this.onAccessibility,
    required this.onOpenMenu,
    required this.onGetStarted,
    this.onSignInRequested,
  });

  final double sidePad;
  final bool isDesktopNav;
  final bool isHighContrast;
  final Color bgColor;
  final Color borderColor;
  final Color headingColor;
  final Color bodyColor;
  final VoidCallback onAbout;
  final VoidCallback onFeatures;
  final VoidCallback onHowItWorks;
  final VoidCallback onAccessibility;
  final VoidCallback onOpenMenu;
  final VoidCallback onGetStarted;
  final VoidCallback? onSignInRequested;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(minHeight: 74),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          bottom: BorderSide(
            color: borderColor,
            width: isHighContrast ? 2 : 1,
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: sidePad, vertical: 10),
          child: Row(
            children: <Widget>[
              // Left: Logo + Wordmark
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const SamanvayaLogo(size: 36),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'SAMANVAYA',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          color: headingColor,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (isDesktopNav) ...<Widget>[
                const Spacer(),
                _NavTextLink(
                  label: 'About',
                  color: bodyColor,
                  onPressed: onAbout,
                ),
                _NavTextLink(
                  label: 'Features',
                  color: bodyColor,
                  onPressed: onFeatures,
                ),
                _NavTextLink(
                  label: 'How It Works',
                  color: bodyColor,
                  onPressed: onHowItWorks,
                ),
                _NavTextLink(
                  label: 'Accessibility',
                  color: bodyColor,
                  onPressed: onAccessibility,
                ),
                const Spacer(),
                if (onSignInRequested != null) ...<Widget>[
                  OutlinedButton(
                    key: const Key('landing_sign_in_button'),
                    onPressed: onSignInRequested,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(88, 44),
                      foregroundColor: headingColor,
                      side: BorderSide(color: borderColor),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Sign in'),
                  ),
                  const SizedBox(width: 10),
                ],
                _PrimaryPillButton(
                  label: 'Get Started',
                  showArrow: false,
                  compact: true,
                  isHighContrast: isHighContrast,
                  onPressed: onGetStarted,
                ),
              ] else ...<Widget>[
                const Spacer(),
                if (onSignInRequested != null)
                  IconButton(
                    key: const Key('landing_sign_in_button'),
                    tooltip: 'Optional sign in',
                    onPressed: onSignInRequested,
                    icon: Icon(Icons.login, color: headingColor),
                  ),
                IconButton(
                  key: const Key('landing_mobile_menu_button'),
                  tooltip: 'Open navigation menu',
                  onPressed: onOpenMenu,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: headingColor,
                  ),
                  icon: const Icon(Icons.menu_rounded),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTextLink extends StatelessWidget {
  const _NavTextLink({
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _PrimaryPillButton extends StatelessWidget {
  const _PrimaryPillButton({
    super.key,
    required this.label,
    required this.isHighContrast,
    required this.onPressed,
    this.showArrow = true,
    this.compact = false,
  });

  final String label;
  final bool isHighContrast;
  final VoidCallback onPressed;
  final bool showArrow;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bg = isHighContrast ? colors.primary : _LandingPalette.forest;
    final fg = isHighContrast ? colors.onPrimary : Colors.white;

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        elevation: 0,
        minimumSize: Size(compact ? 124 : 176, compact ? 44 : 52),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 22 : 28,
          vertical: compact ? 10 : 14,
        ),
        shape: const StadiumBorder(),
        textStyle: TextStyle(
          fontSize: compact ? 14 : 15.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (showArrow) ...<Widget>[
            const SizedBox(width: 8),
            const Icon(Icons.north_east_rounded, size: 17),
          ],
        ],
      ),
    );
  }
}

class _SecondaryPillButton extends StatelessWidget {
  const _SecondaryPillButton({
    super.key,
    required this.label,
    required this.warmWhite,
    required this.headingColor,
    required this.borderColor,
    required this.isHighContrast,
    required this.onPressed,
  });

  final String label;
  final Color warmWhite;
  final Color headingColor;
  final Color borderColor;
  final bool isHighContrast;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: warmWhite,
        foregroundColor: headingColor,
        minimumSize: const Size(176, 52),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        side: BorderSide(
          color: borderColor,
          width: isHighContrast ? 2 : 1.15,
        ),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      child: Text(label),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.item,
    required this.headingColor,
    required this.bodyColor,
    required this.accentColor,
    this.leftPadding = 0,
    this.rightPadding = 0,
  });

  final _FeatureSpec item;
  final Color headingColor;
  final Color bodyColor;
  final Color accentColor;
  final double leftPadding;
  final double rightPadding;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(leftPadding, 30, rightPadding, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                item.number,
                style: textTheme.labelMedium?.copyWith(
                  color: accentColor,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(width: 12),
              Icon(item.icon, size: 20, color: accentColor),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            item.title,
            style: textTheme.titleLarge?.copyWith(
              color: headingColor,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.description,
            style: textTheme.bodyLarge?.copyWith(
              color: bodyColor,
              height: 1.5,
            ),
          ),
          if (item.disclosure != null) ...<Widget>[
            const SizedBox(height: 10),
            Text(
              item.disclosure!,
              style: textTheme.bodySmall?.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StepColumn extends StatelessWidget {
  const _StepColumn({
    required this.step,
    required this.headingColor,
    required this.bodyColor,
    required this.accentColor,
    required this.borderColor,
  });

  final _StepSpec step;
  final Color headingColor;
  final Color bodyColor;
  final Color accentColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Divider(color: borderColor, height: 1),
        const SizedBox(height: 20),
        Text(
          step.number,
          style: textTheme.labelMedium?.copyWith(
            color: accentColor,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.6,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          step.title,
          style: textTheme.titleLarge?.copyWith(
            color: headingColor,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          step.description,
          style: textTheme.bodyMedium?.copyWith(
            color: bodyColor,
            height: 1.55,
          ),
        ),
      ],
    );
  }
}

class _EditorialNote extends StatelessWidget {
  const _EditorialNote({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.body,
    required this.headingColor,
    required this.bodyColor,
    required this.accentColor,
  });

  final String eyebrow;
  final String title;
  final String body;
  final Color headingColor;
  final Color bodyColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          eyebrow,
          style: textTheme.labelSmall?.copyWith(
            color: accentColor,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.9,
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(
            title,
            style: textTheme.headlineSmall?.copyWith(
              color: headingColor,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          body,
          style: textTheme.bodyLarge?.copyWith(
            color: bodyColor,
            height: 1.6,
          ),
        ),
      ],
    );
  }
}

/// Minimal brand-aligned visual fallback if the hero asset cannot be loaded.
