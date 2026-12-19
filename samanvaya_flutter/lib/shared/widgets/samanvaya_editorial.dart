// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../app/theme/accessibility_theme_extension.dart';

/// Small uppercase tracked eyebrow label used above editorial headings.
class SamanvayaEyebrow extends StatelessWidget {
  const SamanvayaEyebrow(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Text(
      text.toUpperCase(),
      style: textTheme.labelSmall?.copyWith(
        color: color ?? colors.onSurfaceVariant,
        letterSpacing: 1.4,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Editorial section heading combining an optional uppercase eyebrow, crisp
/// headline, and optional trailing control.
class SamanvayaSectionHeader extends StatelessWidget {
  const SamanvayaSectionHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.trailing,
  });

  final String title;
  final String? eyebrow;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final a11y = AccessibilityThemeExtension.of(context);

    final headingColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (eyebrow != null) ...<Widget>[
          SamanvayaEyebrow(eyebrow!),
          const SizedBox(height: 4),
        ],
        Text(title, style: textTheme.titleLarge),
      ],
    );

    if (trailing == null) {
      return headingColumn;
    }

    return Wrap(
      spacing: a11y.itemSpacing,
      runSpacing: 8,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[headingColumn, trailing!],
    );
  }
}

/// Signature dark espresso hero panel mirroring the editorial design system.
///
/// Adapts automatically in dark mode and pure black/white high-contrast modes.
class SamanvayaHeroPanel extends StatelessWidget {
  const SamanvayaHeroPanel({
    super.key,
    this.eyebrow,
    required this.child,
    this.padding,
  });

  final String? eyebrow;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(a11y.cardPadding + 4),
      decoration: BoxDecoration(
        color: a11y.heroSurface,
        borderRadius: BorderRadius.circular(a11y.cardRadius + 2),
        border: Border.all(
          color: a11y.highContrast
              ? colors.onSurface
              : a11y.onHeroSurface.withValues(alpha: 0.14),
          width: a11y.borderWidth,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: a11y.onHeroSurface),
        child: IconTheme.merge(
          data: IconThemeData(color: a11y.onHeroSurface),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (eyebrow != null) ...<Widget>[
                SamanvayaEyebrow(eyebrow!, color: a11y.onHeroMuted),
                SizedBox(height: a11y.itemSpacing - 2),
              ],
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Subtle pill badge pairing an icon or dot with an explicit text label
/// (never conveying status through color alone).
class SamanvayaStatusPill extends StatelessWidget {
  const SamanvayaStatusPill({
    super.key,
    required this.label,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
  });

  final String label;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final a11y = AccessibilityThemeExtension.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final fg = foregroundColor ?? colors.onSurface;
    final bg = backgroundColor ?? a11y.secondarySurface;
    final border =
        borderColor ??
        (a11y.highContrast ? colors.onSurface : a11y.subtleBorder);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: a11y.borderWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            ExcludeSemantics(child: Icon(icon, size: 14, color: fg)),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              style: textTheme.labelMedium?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
