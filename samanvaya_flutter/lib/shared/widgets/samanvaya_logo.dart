import 'dart:math' as math;

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Harmonious global green & white brand palette aligned with `SamanvayaColors`
/// for the inclusive landing page, profile selection, and brand mark.
abstract final class SamanvayaBrandPalette {
  static const Color cream = Color(0xFFF7F4EA);
  static const Color ivory = Color(0xFFFFFFFF);
  static const Color sage = Color(0xFF52765E);
  static const Color sageSoft = Color(0xFFE4ECE5);
  static const Color sageLight = Color(0xFF89AD94);
  static const Color forest = Color(0xFF224234);
  static const Color forestDeep = Color(0xFF183126);
  static const Color espresso = Color(0xFF20382C);
  static const Color border = Color(0xFFD4DED4);
  static const Color mutedInk = Color(0xFF486153);
}

/// Original geometric SAMANVAYA emblem representing connection and inclusion.
///
/// Three intersecting circular arcs symbolize visual, hearing, and speech
/// accessibility meeting at a shared center node.
class SamanvayaLogo extends StatelessWidget {
  const SamanvayaLogo({
    super.key,
    this.size = 44,
    this.inverted = false,
  });

  final double size;

  /// When `true`, renders light cream/sage strokes for dark forest surfaces.
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'SAMANVAYA brand emblem',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _SamanvayaEmblemPainter(inverted: inverted),
        ),
      ),
    );
  }
}

class _SamanvayaEmblemPainter extends CustomPainter {
  const _SamanvayaEmblemPainter({required this.inverted});

  final bool inverted;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = math.min(size.width, size.height);
    final rect = Offset.zero & size;
    final radius = Radius.circular(dim * 0.24);
    final bgColor = inverted
        ? SamanvayaBrandPalette.ivory.withValues(alpha: 0.14)
        : SamanvayaBrandPalette.forest;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      Paint()..color = bgColor,
    );

    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = dim * 0.36;
    final strokeWidth = math.max(1.4, dim * 0.048);

    // Subtle outer enclosing circle.
    canvas.drawCircle(
      center,
      outerRadius,
      Paint()
        ..color = SamanvayaBrandPalette.cream.withValues(alpha: 0.88)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 0.72,
    );

    // Three intersecting sensory circles spaced 120 degrees apart.
    final arcOffset = outerRadius * 0.36;
    final arcRadius = outerRadius * 0.46;
    for (var i = 0; i < 3; i++) {
      final angle = (-90 + i * 120) * math.pi / 180;
      final cx = center.dx + arcOffset * math.cos(angle);
      final cy = center.dy + arcOffset * math.sin(angle);
      final color = i == 1
          ? SamanvayaBrandPalette.sageLight
          : SamanvayaBrandPalette.ivory;
      canvas.drawCircle(
        Offset(cx, cy),
        arcRadius,
        Paint()
          ..color = color.withValues(alpha: 0.96)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth * 0.62,
      );
    }

    // Shared center node symbolizing unity across abilities.
    canvas.drawCircle(
      center,
      outerRadius * 0.14,
      Paint()..color = SamanvayaBrandPalette.sageLight,
    );
  }

  @override
  bool shouldRepaint(covariant _SamanvayaEmblemPainter oldDelegate) =>
      oldDelegate.inverted != inverted;
}

/// Combined brand mark and wordmark used across onboarding and navigation.
class SamanvayaWordmark extends StatelessWidget {
  const SamanvayaWordmark({
    super.key,
    this.logoSize = 36,
    this.inverted = false,
    this.compact = false,
  });

  final double logoSize;
  final bool inverted;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final primary = inverted
        ? SamanvayaBrandPalette.cream
        : SamanvayaBrandPalette.forest;
    final secondary = inverted
        ? SamanvayaBrandPalette.cream.withValues(alpha: 0.78)
        : SamanvayaBrandPalette.mutedInk;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SamanvayaLogo(size: logoSize, inverted: inverted),
        if (!compact) ...<Widget>[
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'SAMANVAYA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: primary,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.2,
                  ),
                ),
                Text(
                  'A world without barriers.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: secondary,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
