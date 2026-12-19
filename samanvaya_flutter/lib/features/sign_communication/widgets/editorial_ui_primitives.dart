// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/sign_editorial_theme.dart';

/// Shared rounded surface card matching Samanvaya's warm editorial design.
class EditorialCard extends StatelessWidget {
  const EditorialCard({
    super.key,
    required this.palette,
    required this.child,
    this.padding,
    this.backgroundColor,
    this.borderRadius = SignEditorialPalette.radiusCard,
  });

  final SignEditorialPalette palette;
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final effectivePadding = padding ?? EdgeInsets.all(palette.cardPadding);
    return Container(
      padding: effectivePadding,
      decoration: BoxDecoration(
        color: backgroundColor ?? palette.cardBackground,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: palette.border, width: palette.borderWidth),
      ),
      child: child,
    );
  }
}

/// Dark espresso editorial brief card used for high-clarity summaries, live
/// sequence briefs, and privacy/readiness telemetry.
class EditorialDarkBriefCard extends StatelessWidget {
  const EditorialDarkBriefCard({
    super.key,
    required this.palette,
    required this.eyebrow,
    required this.title,
    required this.textScale,
    this.subtitle,
    this.metrics = const [],
    this.tags = const [],
  });

  final SignEditorialPalette palette;
  final String eyebrow;
  final String title;
  final String? subtitle;
  final double textScale;
  final List<({String label, String value})> metrics;
  final List<String> tags;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(palette.cardPadding),
      decoration: BoxDecoration(
        color: palette.darkHeroSurface,
        borderRadius: BorderRadius.circular(SignEditorialPalette.radiusCard),
        border: palette.highContrast
            ? Border.all(color: palette.border, width: palette.borderWidth)
            : Border.all(color: palette.darkHeroDivider, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            eyebrow.toUpperCase(),
            style: TextStyle(
              fontSize: 10.5 * textScale,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.5,
              color: palette.highContrast
                  ? palette.onDarkHeroSecondary
                  : SignEditorialPalette.warmBronze,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 20 * textScale,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              height: 1.15,
              color: palette.onDarkHeroPrimary,
            ),
          ),
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 12.5 * textScale,
                height: 1.4,
                color: palette.onDarkHeroSecondary,
              ),
            ),
          ],
          if (metrics.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(color: palette.darkHeroDivider, height: 1, thickness: 1),
            const SizedBox(height: 12),
            for (var i = 0; i < metrics.length; i++) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      metrics[i].label,
                      style: TextStyle(
                        fontSize: 12.5 * textScale,
                        color: palette.onDarkHeroSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    flex: 5,
                    child: Text(
                      metrics[i].value,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 13.5 * textScale,
                        fontWeight: FontWeight.w700,
                        fontFeatures: SignEditorialTheme.tabularFigures,
                        color: palette.onDarkHeroPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              if (i != metrics.length - 1) const SizedBox(height: 8),
            ],
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in tags)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.onDarkHeroPrimary.withAlpha(22),
                      borderRadius: BorderRadius.circular(
                        SignEditorialPalette.radiusPill,
                      ),
                      border: Border.all(
                        color: palette.darkHeroDivider,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        fontSize: 11 * textScale,
                        fontWeight: FontWeight.w500,
                        color: palette.onDarkHeroPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Editorial uppercase eyebrow + section heading pair.
class EditorialSectionHeader extends StatelessWidget {
  const EditorialSectionHeader({
    super.key,
    required this.palette,
    required this.eyebrow,
    required this.title,
    required this.textScale,
    this.subtitle,
    this.trailing,
  });

  final SignEditorialPalette palette;
  final String eyebrow;
  final String title;
  final double textScale;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final headerText = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: SignEditorialTheme.eyebrowStyle(palette, textScale),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: SignEditorialTheme.sectionTitleStyle(palette, textScale),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: SignEditorialTheme.bodyMutedStyle(palette, textScale),
          ),
        ],
      ],
    );

    if (trailing == null) {
      return headerText;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final stackTrailing = constraints.maxWidth < 340 * textScale;
        if (stackTrailing) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [headerText, const SizedBox(height: 10), trailing!],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: headerText),
            const SizedBox(width: 12),
            trailing!,
          ],
        );
      },
    );
  }
}

/// Quiet editorial pill badge with subtle dot or icon.
class EditorialPillBadge extends StatelessWidget {
  const EditorialPillBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.textScale,
    this.borderWidth = 1.0,
    this.icon,
    this.dotColor,
    this.fontWeight = FontWeight.w600,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final double textScale;
  final double borderWidth;
  final IconData? icon;
  final Color? dotColor;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(SignEditorialPalette.radiusPill),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 7),
          ] else if (icon != null) ...[
            Icon(icon, size: 15, color: foregroundColor),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: foregroundColor,
                fontWeight: fontWeight,
                fontSize: 11.5 * textScale,
                fontFeatures: SignEditorialTheme.tabularFigures,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
