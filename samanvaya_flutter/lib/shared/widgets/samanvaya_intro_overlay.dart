import 'dart:math' as math;
import 'dart:ui' show PathMetric, lerpDouble;

// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'samanvaya_logo.dart';

/// Full-screen, Flutter-native cinematic brand introduction for SAMANVAYA.
///
/// Four carefully timed scenes (4.8 seconds total):
/// - **Scene 1 (0.0–1.2 s):** Forest-green and sage-green geometric leader
///   lines with crisp 90°/45° bends enter from all four edges of the viewport.
/// - **Scene 2 (1.2–2.8 s):** Lines converge into the center and progressively
///   path-trace the SAMANVAYA emblem and full outlined `SAMANVAYA` wordmark via
///   [PathMetric.extractPath].
/// - **Scene 3 (2.8–4.0 s):** Edge lines recede as the outlined emblem and
///   wordmark smoothly transition to solid forest-green & sage-green brand
///   colors, followed by the staggered reveal of both taglines.
/// - **Scene 4 (4.0–4.8 s):** The overlay dissolves cleanly with a subtle lift
///   into the underlying `SamanvayaLandingScreen` with zero white flash or
///   layout jump.
///
/// Accessibility safeguards:
/// - Always shows an accessible, focusable **Skip Intro** pill (`>= 48dp`).
/// - Respects OS and app reduced-motion preferences with a brief, calm static
///   reveal instead of moving lines.
/// - Never plays audio, never flashes, and never blocks backend session
///   restoration.
class SamanvayaIntroOverlay extends StatefulWidget {
  const SamanvayaIntroOverlay({
    super.key,
    required this.onComplete,
    this.reduceMotion = false,
    this.highContrast = false,
    this.totalDuration = defaultDuration,
  });

  /// Total playback duration for the four-scene introduction.
  static const Duration defaultDuration = Duration(milliseconds: 4800);

  /// Brief calm reveal duration used when reduced motion is enabled.
  static const Duration reducedMotionDuration = Duration(milliseconds: 650);

  /// Called once the animation completes or the user activates **Skip Intro**.
  final VoidCallback onComplete;

  /// When `true`, skips moving line-drawing and shows a brief static reveal.
  final bool reduceMotion;

  /// Strengthens foreground/background contrast when high contrast is enabled.
  final bool highContrast;

  /// Overridable animation length (defaults to 4.8 seconds).
  final Duration totalDuration;

  @override
  State<SamanvayaIntroOverlay> createState() => _SamanvayaIntroOverlayState();
}

class _SamanvayaIntroOverlayState extends State<SamanvayaIntroOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _completed = false;
  bool _reducedMode = false;

  @override
  void initState() {
    super.initState();
    _reducedMode = widget.reduceMotion;
    _controller = AnimationController(
      vsync: this,
      duration: _reducedMode
          ? SamanvayaIntroOverlay.reducedMotionDuration
          : widget.totalDuration,
    );
    _controller.addStatusListener(_handleStatus);
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final systemReduce =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final effectiveReduce = widget.reduceMotion || systemReduce;
    if (effectiveReduce && !_reducedMode && !_completed) {
      _reducedMode = true;
      _controller
        ..stop()
        ..duration = SamanvayaIntroOverlay.reducedMotionDuration
        ..forward(from: 0.0);
    }
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _finish();
    }
  }

  void _finish() {
    if (_completed) return;
    _completed = true;
    _controller.stop();
    if (mounted) {
      widget.onComplete();
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.highContrast
        ? Colors.white
        : SamanvayaBrandPalette.cream;
    final forest = widget.highContrast
        ? Colors.black
        : SamanvayaBrandPalette.forest;
    final sage = widget.highContrast
        ? const Color(0xFF1A1A1A)
        : SamanvayaBrandPalette.sage;
    final sageLight = widget.highContrast
        ? Colors.black
        : SamanvayaBrandPalette.sageLight;
    final ink = widget.highContrast
        ? Colors.black
        : SamanvayaBrandPalette.espresso;
    final mutedInk = widget.highContrast
        ? const Color(0xFF222222)
        : SamanvayaBrandPalette.mutedInk;
    final buttonBorder = widget.highContrast
        ? Colors.black
        : SamanvayaBrandPalette.border;

    return Semantics(
      label:
          'SAMANVAYA introduction. A world without barriers. '
          'Different abilities. Equal possibilities.',
      container: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final raw = _controller.value;

          // Map normalized timeline [0..1] across the 4 scenes.
          // Scene 1: 0.00–0.25 (0.0–1.2s)
          // Scene 2: 0.25–0.583 (1.2–2.8s)
          // Scene 3: 0.583–0.833 (2.8–4.0s)
          // Scene 4: 0.833–1.00 (4.0–4.8s)
          final double leaderDraw;
          final double leaderOpacity;
          final double emblemTrace;
          final double wordmarkTrace;
          final double brandFill;
          final double tagline1;
          final double tagline2;
          final double overlayOpacity;
          final double brandLiftY;
          final double brandScale;

          if (_reducedMode) {
            leaderDraw = 0.0;
            leaderOpacity = 0.0;
            emblemTrace = 1.0;
            wordmarkTrace = 1.0;
            brandFill = 1.0;
            tagline1 = 1.0;
            tagline2 = 1.0;
            overlayOpacity = 1.0 - _interval(raw, 0.72, 1.0, Curves.easeOut);
            brandLiftY = 0.0;
            brandScale = 1.0;
          } else {
            leaderDraw = _interval(raw, 0.00, 0.34, Curves.easeInOutCubic);
            leaderOpacity =
                1.0 - _interval(raw, 0.54, 0.70, Curves.easeOutCubic);
            emblemTrace = _interval(raw, 0.20, 0.52, Curves.easeInOutCubic);
            wordmarkTrace = _interval(raw, 0.24, 0.59, Curves.easeInOutCubic);
            brandFill = _interval(raw, 0.56, 0.74, Curves.easeInOutCubic);
            tagline1 = _interval(raw, 0.62, 0.76, Curves.easeOutCubic);
            tagline2 = _interval(raw, 0.70, 0.84, Curves.easeOutCubic);
            final exit = _interval(raw, 0.833, 1.00, Curves.easeInOutCubic);
            overlayOpacity = 1.0 - exit;
            brandLiftY = -22.0 * exit;
            brandScale = lerpDouble(1.0, 0.96, exit) ?? 1.0;
          }

          return IgnorePointer(
            ignoring: overlayOpacity <= 0.02,
            child: Opacity(
              opacity: overlayOpacity.clamp(0.0, 1.0),
              child: Material(
                color: bgColor,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    // Full-screen geometric canvas (leader lines + logo + wordmark).
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _SamanvayaIntroPainter(
                          leaderDraw: leaderDraw,
                          leaderOpacity: leaderOpacity,
                          emblemTrace: emblemTrace,
                          wordmarkTrace: wordmarkTrace,
                          brandFill: brandFill,
                          brandLiftY: brandLiftY,
                          brandScale: brandScale,
                          forest: forest,
                          sage: sage,
                          sageLight: sageLight,
                          cream: bgColor,
                          ivory: Colors.white,
                          highContrast: widget.highContrast,
                        ),
                      ),
                    ),

                    // Crisp vector-aligned taglines beneath the formed wordmark.
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isCompact = constraints.maxWidth < 600;
                        final taglineTopOffset = isCompact ? 82.0 : 104.0;
                        return Center(
                          child: Transform.translate(
                            offset: Offset(0, taglineTopOffset + brandLiftY),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Opacity(
                                    opacity: tagline1,
                                    child: Transform.translate(
                                      offset: Offset(0, (1 - tagline1) * 10),
                                      child: Text(
                                        'A world without barriers.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: isCompact ? 15 : 19,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: isCompact ? 1.8 : 2.6,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Opacity(
                                    opacity: tagline2,
                                    child: Transform.translate(
                                      offset: Offset(0, (1 - tagline2) * 8),
                                      child: Text(
                                        'Different abilities. Equal possibilities.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: isCompact ? 13 : 15,
                                          fontWeight: FontWeight.w500,
                                          letterSpacing: 0.4,
                                          color: mutedInk,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    // Accessible Skip Intro button available from frame 0.
                    SafeArea(
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Semantics(
                            button: true,
                            label:
                                'Skip Intro and go to SAMANVAYA landing page',
                            child: OutlinedButton.icon(
                              key: const Key('intro_skip_button'),
                              autofocus: false,
                              onPressed: _finish,
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(128, 48),
                                backgroundColor: Colors.white,
                                foregroundColor: ink,
                                side: BorderSide(
                                  color: buttonBorder,
                                  width: widget.highContrast ? 2 : 1.2,
                                ),
                                shape: const StadiumBorder(),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                                elevation: 0,
                              ),
                              icon: const Icon(
                                Icons.skip_next_rounded,
                                size: 18,
                              ),
                              label: const Text(
                                'Skip Intro',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

double _interval(double t, double begin, double end, Curve curve) {
  if (t <= begin) return 0.0;
  if (t >= end) return 1.0;
  final local = (t - begin) / (end - begin);
  return curve.transform(local.clamp(0.0, 1.0));
}

class _SamanvayaIntroPainter extends CustomPainter {
  const _SamanvayaIntroPainter({
    required this.leaderDraw,
    required this.leaderOpacity,
    required this.emblemTrace,
    required this.wordmarkTrace,
    required this.brandFill,
    required this.brandLiftY,
    required this.brandScale,
    required this.forest,
    required this.sage,
    required this.sageLight,
    required this.cream,
    required this.ivory,
    required this.highContrast,
  });

  final double leaderDraw;
  final double leaderOpacity;
  final double emblemTrace;
  final double wordmarkTrace;
  final double brandFill;
  final double brandLiftY;
  final double brandScale;
  final Color forest;
  final Color sage;
  final Color sageLight;
  final Color cream;
  final Color ivory;
  final bool highContrast;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final isCompact = size.width < 600;

    // Responsive lockup dimensions preserving balanced proportions.
    final lockupWidth = math.min(
      size.width * (isCompact ? 0.86 : 0.62),
      isCompact ? 380.0 : 660.0,
    );
    final wordmarkHeight = lockupWidth * 0.125;
    final emblemSize = isCompact
        ? math.min(68.0, lockupWidth * 0.22)
        : math.min(86.0, lockupWidth * 0.14);
    final gapBetweenEmblemAndWord = isCompact ? 16.0 : 22.0;

    final emblemCenter = Offset(
      center.dx,
      center.dy -
          wordmarkHeight * 0.5 -
          gapBetweenEmblemAndWord -
          emblemSize * 0.5 +
          brandLiftY,
    );
    final wordmarkRect = Rect.fromCenter(
      center: Offset(center.dx, center.dy - 6 + brandLiftY),
      width: lockupWidth,
      height: wordmarkHeight,
    );

    // Scene 1 & fade-out: Geometric connecting lines entering from all 4 edges.
    if (leaderDraw > 0 && leaderOpacity > 0.01) {
      _paintLeaderLines(
        canvas: canvas,
        size: size,
        emblemCenter: emblemCenter,
        emblemSize: emblemSize,
        wordmarkRect: wordmarkRect,
      );
    }

    canvas.save();
    canvas.translate(center.dx, center.dy + brandLiftY);
    canvas.scale(brandScale, brandScale);
    canvas.translate(-center.dx, -(center.dy + brandLiftY));

    // Scene 2 & 3: SAMANVAYA geometric emblem (path-traced -> solid fill).
    _paintEmblem(canvas, emblemCenter, emblemSize);

    // Scene 2 & 3: Full outlined geometric `SAMANVAYA` wordmark (traced -> solid).
    _paintWordmark(canvas, wordmarkRect);

    canvas.restore();
  }

  void _paintLeaderLines({
    required Canvas canvas,
    required Size size,
    required Offset emblemCenter,
    required double emblemSize,
    required Rect wordmarkRect,
  }) {
    final w = size.width;
    final h = size.height;
    final emHalf = emblemSize * 0.5;
    final strokeWidth = highContrast ? 1.8 : 1.35;

    final paths = <(Path, Color)>[
      // Left edge → horizontal bend → joins left side of wordmark ("S")
      (
        Path()
          ..moveTo(0, wordmarkRect.center.dy - h * 0.14)
          ..lineTo(wordmarkRect.left * 0.42, wordmarkRect.center.dy - h * 0.14)
          ..lineTo(wordmarkRect.left * 0.62, wordmarkRect.top)
          ..lineTo(wordmarkRect.left, wordmarkRect.top),
        forest,
      ),
      // Left lower edge → stepped bend → joins wordmark bottom-left
      (
        Path()
          ..moveTo(0, h * 0.72)
          ..lineTo(w * 0.16, h * 0.72)
          ..lineTo(w * 0.24, wordmarkRect.bottom + 26)
          ..lineTo(
            wordmarkRect.left + wordmarkRect.width * 0.18,
            wordmarkRect.bottom + 26,
          )
          ..lineTo(
            wordmarkRect.left + wordmarkRect.width * 0.18,
            wordmarkRect.bottom,
          ),
        sage,
      ),
      // Top-left edge → crisp elbow → top of emblem
      (
        Path()
          ..moveTo(w * 0.30, 0)
          ..lineTo(w * 0.30, emblemCenter.dy - emHalf - 36)
          ..lineTo(
            emblemCenter.dx - emHalf * 0.55,
            emblemCenter.dy - emHalf - 36,
          )
          ..lineTo(emblemCenter.dx - emHalf * 0.55, emblemCenter.dy - emHalf),
        sage,
      ),
      // Top-right edge → chamfered bend → right edge of emblem
      (
        Path()
          ..moveTo(w * 0.72, 0)
          ..lineTo(w * 0.72, emblemCenter.dy - 22)
          ..lineTo(emblemCenter.dx + emHalf + 26, emblemCenter.dy - 22)
          ..lineTo(emblemCenter.dx + emHalf + 26, emblemCenter.dy)
          ..lineTo(emblemCenter.dx + emHalf, emblemCenter.dy),
        forest,
      ),
      // Right edge → sweeping angled bend → joins right end of wordmark ("A")
      (
        Path()
          ..moveTo(w, wordmarkRect.top - h * 0.10)
          ..lineTo(
            wordmarkRect.right + (w - wordmarkRect.right) * 0.45,
            wordmarkRect.top - h * 0.10,
          )
          ..lineTo(
            wordmarkRect.right + (w - wordmarkRect.right) * 0.22,
            wordmarkRect.top + 8,
          )
          ..lineTo(wordmarkRect.right, wordmarkRect.top + 8),
        forest,
      ),
      // Right lower edge → stepped horizontal → center-right of wordmark ("Y")
      (
        Path()
          ..moveTo(w, h * 0.68)
          ..lineTo(w * 0.80, h * 0.68)
          ..lineTo(
            wordmarkRect.left + wordmarkRect.width * 0.74,
            wordmarkRect.bottom + 34,
          )
          ..lineTo(
            wordmarkRect.left + wordmarkRect.width * 0.74,
            wordmarkRect.bottom,
          ),
        sage,
      ),
      // Bottom center-left → straight rise → joins center "V"
      (
        Path()
          ..moveTo(w * 0.44, h)
          ..lineTo(w * 0.44, wordmarkRect.bottom + 54)
          ..lineTo(wordmarkRect.center.dx - 16, wordmarkRect.bottom + 54)
          ..lineTo(wordmarkRect.center.dx - 16, wordmarkRect.bottom),
        forest,
      ),
      // Bottom-right → clean angle → joins right-side "A"
      (
        Path()
          ..moveTo(w * 0.60, h)
          ..lineTo(w * 0.60, wordmarkRect.bottom + 42)
          ..lineTo(
            wordmarkRect.left + wordmarkRect.width * 0.86,
            wordmarkRect.bottom + 42,
          )
          ..lineTo(
            wordmarkRect.left + wordmarkRect.width * 0.86,
            wordmarkRect.bottom,
          ),
        sage,
      ),
    ];

    for (var i = 0; i < paths.length; i++) {
      final (path, baseColor) = paths[i];
      // Subtle staggered entrance so lines arrive rhythmically.
      final stagger = (i % 4) * 0.05;
      final localDraw = _interval(
        leaderDraw,
        stagger,
        1.0,
        Curves.easeInOutCubic,
      );
      if (localDraw <= 0) continue;

      final paint = Paint()
        ..color = baseColor.withValues(
          alpha: (0.78 * leaderOpacity).clamp(0, 1),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.miter;

      _drawProgressivePath(canvas, path, localDraw, paint);

      // Tiny crisp traveling node dot while drawing (no glow/flash).
      if (localDraw < 0.99 && leaderOpacity > 0.25) {
        final metrics = path.computeMetrics().toList();
        if (metrics.isNotEmpty) {
          final m = metrics.last;
          final tangent = m.getTangentForOffset(m.length * localDraw);
          if (tangent != null) {
            canvas.drawCircle(
              tangent.position,
              strokeWidth * 1.45,
              Paint()
                ..color = baseColor.withValues(
                  alpha: leaderOpacity.clamp(0, 1),
                ),
            );
          }
        }
      }
    }
  }

  void _paintEmblem(Canvas canvas, Offset center, double dim) {
    final rect = Rect.fromCenter(center: center, width: dim, height: dim);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(dim * 0.24));
    final outerRadius = dim * 0.36;
    final strokeW = math.max(1.5, dim * 0.048);

    final outlinePath = Path()..addRRect(rrect);
    final outerCircle = Path()
      ..addOval(Rect.fromCircle(center: center, radius: outerRadius));

    final arcOffset = outerRadius * 0.36;
    final arcRadius = outerRadius * 0.46;
    final sensoryPaths = <Path>[];
    for (var i = 0; i < 3; i++) {
      final angle = (-90 + i * 120) * math.pi / 180;
      final cx = center.dx + arcOffset * math.cos(angle);
      final cy = center.dy + arcOffset * math.sin(angle);
      sensoryPaths.add(
        Path()
          ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: arcRadius)),
      );
    }

    // Fill transitions smoothly in Scene 3 (2.8–4.0s).
    if (brandFill > 0.01) {
      canvas.drawRRect(
        rrect,
        Paint()..color = forest.withValues(alpha: brandFill.clamp(0, 1)),
      );
    }

    // Traced outline fades gently into solid emblem edge.
    final outlineAlpha = (1.0 - brandFill * 0.75).clamp(0.0, 1.0);
    if (emblemTrace > 0.01 && outlineAlpha > 0.01) {
      _drawProgressivePath(
        canvas,
        outlinePath,
        _interval(emblemTrace, 0.0, 0.65, Curves.easeInOutCubic),
        Paint()
          ..color = forest.withValues(alpha: outlineAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW * 0.55
          ..strokeCap = StrokeCap.round,
      );
    }

    // Outer enclosing ring blends from forest-green outline to warm cream inside badge.
    final ringColor = Color.lerp(forest, cream, brandFill) ?? forest;
    _drawProgressivePath(
      canvas,
      outerCircle,
      _interval(emblemTrace, 0.15, 0.80, Curves.easeInOutCubic),
      Paint()
        ..color = ringColor.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 0.72,
    );

    // Three intersecting sensory circles (visual, hearing, speech).
    for (var i = 0; i < sensoryPaths.length; i++) {
      final start = 0.25 + i * 0.12;
      final tracedColor = i == 1 ? sage : forest;
      final solidColor = i == 1 ? sageLight : ivory;
      final color =
          Color.lerp(tracedColor, solidColor, brandFill) ?? tracedColor;
      _drawProgressivePath(
        canvas,
        sensoryPaths[i],
        _interval(
          emblemTrace,
          start,
          math.min(1.0, start + 0.52),
          Curves.easeInOutCubic,
        ),
        Paint()
          ..color = color.withValues(alpha: 0.96)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW * 0.62,
      );
    }

    // Center unity node scales in cleanly during completion.
    final nodeProgress = _interval(emblemTrace, 0.72, 1.0, Curves.easeOutCubic);
    if (nodeProgress > 0.01) {
      canvas.drawCircle(
        center,
        outerRadius * 0.14 * nodeProgress,
        Paint()..color = Color.lerp(sage, sageLight, brandFill) ?? sageLight,
      );
    }
  }

  void _paintWordmark(Canvas canvas, Rect rect) {
    final glyphs = _buildWordmarkGlyphs(rect);
    final outlineStroke = math.max(1.25, rect.height * 0.036);
    final solidStroke = math.max(4.4, rect.height * 0.145);

    // Stagger each letter slightly left→right so lines appear to construct it.
    final count = glyphs.length;
    for (var i = 0; i < count; i++) {
      final (path, accent) = glyphs[i];
      final start = (i / (count + 2.2)) * 0.58;
      final end = math.min(1.0, start + 0.52);
      final localTrace = _interval(
        wordmarkTrace,
        start,
        end,
        Curves.easeInOutCubic,
      );
      if (localTrace <= 0) continue;

      final solidColor = accent ? sage : forest;

      // Progressive crisp thin outlined stroke (Scene 2).
      final outlineAlpha = (1.0 - brandFill).clamp(0.0, 1.0);
      if (outlineAlpha > 0.01) {
        _drawProgressivePath(
          canvas,
          path,
          localTrace,
          Paint()
            ..color = solidColor.withValues(alpha: outlineAlpha)
            ..style = PaintingStyle.stroke
            ..strokeWidth = outlineStroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }

      // Smooth thickening & solid brand color fill (Scene 3).
      if (brandFill > 0.01) {
        final effectiveWidth =
            lerpDouble(outlineStroke, solidStroke, brandFill) ?? solidStroke;
        final fillPaint = Paint()
          ..color = solidColor.withValues(alpha: brandFill.clamp(0, 1))
          ..style = PaintingStyle.stroke
          ..strokeWidth = effectiveWidth
          ..strokeCap = StrokeCap.square
          ..strokeJoin = StrokeJoin.miter;
        canvas.drawPath(path, fillPaint);
      }
    }
  }

  /// Original balanced geometric monoline vector paths for `S A M A N V A Y A`.
  /// Every tuple contains `(path, isSageAccent)`.
  List<(Path, bool)> _buildWordmarkGlyphs(Rect bounds) {
    const letters = 'SAMANVAYA';
    // Relative glyph widths in cap-height units (`h = 1.0`).
    const widths = <String, double>{
      'S': 0.72,
      'A': 0.78,
      'M': 0.90,
      'N': 0.74,
      'V': 0.78,
      'Y': 0.76,
    };
    const tracking = 0.30;

    var totalUnits = 0.0;
    for (var i = 0; i < letters.length; i++) {
      totalUnits += widths[letters[i]] ?? 0.75;
      if (i < letters.length - 1) totalUnits += tracking;
    }

    final unit = math.min(bounds.width / totalUnits, bounds.height);
    final actualWidth = totalUnits * unit;
    var cursorX = bounds.left + (bounds.width - actualWidth) / 2;
    final top = bounds.top + (bounds.height - unit) / 2;
    final bottom = top + unit;
    final midY = top + unit * 0.50;

    final result = <(Path, bool)>[];
    for (var i = 0; i < letters.length; i++) {
      final ch = letters[i];
      final gw = (widths[ch] ?? 0.75) * unit;
      final left = cursorX;
      final right = left + gw;
      final cx = left + gw * 0.5;
      final p = Path();
      var isAccent = false;

      switch (ch) {
        case 'S':
          p
            ..moveTo(right - gw * 0.06, top + unit * 0.14)
            ..cubicTo(
              right - gw * 0.14,
              top - unit * 0.02,
              left + gw * 0.06,
              top - unit * 0.02,
              left + gw * 0.06,
              top + unit * 0.24,
            )
            ..cubicTo(
              left + gw * 0.06,
              top + unit * 0.44,
              right - gw * 0.04,
              top + unit * 0.46,
              right - gw * 0.04,
              top + unit * 0.74,
            )
            ..cubicTo(
              right - gw * 0.04,
              bottom + unit * 0.02,
              left + gw * 0.10,
              bottom + unit * 0.02,
              left + gw * 0.04,
              bottom - unit * 0.14,
            );
        case 'A':
          p
            ..moveTo(left + gw * 0.02, bottom)
            ..lineTo(cx, top)
            ..lineTo(right - gw * 0.02, bottom)
            ..moveTo(left + gw * 0.22, top + unit * 0.65)
            ..lineTo(right - gw * 0.22, top + unit * 0.65);
        case 'M':
          p
            ..moveTo(left + gw * 0.03, bottom)
            ..lineTo(left + gw * 0.03, top)
            ..lineTo(cx, top + unit * 0.62)
            ..lineTo(right - gw * 0.03, top)
            ..lineTo(right - gw * 0.03, bottom);
        case 'N':
          p
            ..moveTo(left + gw * 0.05, bottom)
            ..lineTo(left + gw * 0.05, top)
            ..lineTo(right - gw * 0.05, bottom)
            ..lineTo(right - gw * 0.05, top);
        case 'V':
          // Subtle sage unity highlight on the central `V` echoing the emblem.
          isAccent = true;
          p
            ..moveTo(left + gw * 0.02, top)
            ..lineTo(cx, bottom)
            ..lineTo(right - gw * 0.02, top);
        case 'Y':
          p
            ..moveTo(left + gw * 0.04, top)
            ..lineTo(cx, midY)
            ..lineTo(right - gw * 0.04, top)
            ..moveTo(cx, midY)
            ..lineTo(cx, bottom);
      }

      result.add((p, isAccent));
      cursorX += gw + tracking * unit;
    }

    return result;
  }

  void _drawProgressivePath(
    Canvas canvas,
    Path path,
    double progress,
    Paint paint,
  ) {
    if (progress <= 0) return;
    if (progress >= 0.999) {
      canvas.drawPath(path, paint);
      return;
    }
    final metrics = path.computeMetrics().toList();
    final totalLength = metrics.fold<double>(
      0.0,
      (sum, PathMetric m) => sum + m.length,
    );
    if (totalLength <= 0) return;

    var remaining = totalLength * progress.clamp(0.0, 1.0);
    for (final metric in metrics) {
      if (remaining <= 0) break;
      final drawLen = math.min(metric.length, remaining);
      canvas.drawPath(metric.extractPath(0, drawLen), paint);
      remaining -= drawLen;
    }
  }

  @override
  bool shouldRepaint(covariant _SamanvayaIntroPainter oldDelegate) =>
      oldDelegate.leaderDraw != leaderDraw ||
      oldDelegate.leaderOpacity != leaderOpacity ||
      oldDelegate.emblemTrace != emblemTrace ||
      oldDelegate.wordmarkTrace != wordmarkTrace ||
      oldDelegate.brandFill != brandFill ||
      oldDelegate.brandLiftY != brandLiftY ||
      oldDelegate.brandScale != brandScale ||
      oldDelegate.forest != forest ||
      oldDelegate.sage != sage ||
      oldDelegate.highContrast != highContrast;
}
