// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Canonical Samanvaya global design system color palette.
///
/// Warm editorial ivory, espresso, muted bronze/terracotta, and sage green
/// tokens tuned for calm readability, visual hierarchy, and WCAG AA contrast.
abstract final class SamanvayaColors {
  // Light editorial surfaces
  static const Color ivory = Color(0xFFF7F4EA);
  static const Color cream = Color(0xFFEFEBDD);
  static const Color card = Color(0xFFFFFEF8);
  static const Color border = Color(0xFFDED8C9);

  // Light editorial inks
  static const Color espresso = Color(0xFF29221D);
  static const Color primaryButton = Color(0xFF30251F);
  static const Color warmGrey = Color(0xFF827B70);
  // Darkened variant ensuring >= 4.5:1 body contrast on ivory and card.
  static const Color warmGreyReadable = Color(0xFF5D564D);

  // Dark editorial hero & surfaces
  static const Color heroDark = Color(0xFF29221D);
  static const Color heroDarkElevated = Color(0xFF362C25);
  static const Color heroDarkBorder = Color(0xFF473B32);
  static const Color heroInk = Color(0xFFFAF7EE);
  static const Color heroMuted = Color(0xFFC6BEB0);

  // Accents & semantic colors
  static const Color bronze = Color(0xFFB58B67);
  static const Color bronzeDark = Color(0xFF8B6443);
  static const Color bronzeSoft = Color(0xFFF1E6DA);

  static const Color sage = Color(0xFF54705B);
  static const Color sageSoft = Color(0xFFE6EDE5);
  static const Color sageDark = Color(0xFF3B5241);

  static const Color errorWarm = Color(0xFF8E3B2B);
  static const Color errorWarmSoft = Color(0xFFF6E7E3);
  static const Color errorWarmDark = Color(0xFF5A2116);

  // Dark mode editorial counterparts
  static const Color darkBackground = Color(0xFF1A1613);
  static const Color darkSurface = Color(0xFF221D19);
  static const Color darkCard = Color(0xFF29231E);
  static const Color darkBorder = Color(0xFF40362F);
  static const Color darkInk = Color(0xFFF5F0E4);
  static const Color darkMuted = Color(0xFFB8B0A3);
  static const Color darkSage = Color(0xFF9EB9A4);
  static const Color darkSageSoft = Color(0xFF27342A);
  static const Color darkError = Color(0xFFF0A293);
  static const Color darkErrorSoft = Color(0xFF44231D);

  // Sensory-friendly calmer light tones
  static const Color sensoryIvory = Color(0xFFF4F2EA);
  static const Color sensoryCream = Color(0xFFEBE8DE);
  static const Color sensoryCard = Color(0xFFFAF9F4);
  static const Color sensoryBorder = Color(0xFFD9D4C8);
}
