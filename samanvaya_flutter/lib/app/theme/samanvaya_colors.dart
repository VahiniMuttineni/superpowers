// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Canonical SAMANVAYA global design system color palette.
///
/// Forest green, sage green, soft green, warm ivory, and pure white tokens
/// tuned for calm readability, visual consistency, and WCAG AA contrast.
abstract final class SamanvayaColors {
  // Light green & white surfaces
  static const Color ivory = Color(0xFFF7F4EA);
  static const Color cream = Color(0xFFE4ECE5);
  static const Color card = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFD4DED4);

  // Light green & white inks
  static const Color espresso = Color(0xFF20382C);
  static const Color primaryButton = Color(0xFF224234);
  static const Color warmGrey = Color(0xFF52765E);
  // Darkened sage-slate ensuring >= 5.5:1 body contrast on ivory, white & soft green.
  static const Color warmGreyReadable = Color(0xFF486153);

  // Forest green hero & highlight panels
  static const Color heroDark = Color(0xFF224234);
  static const Color heroDarkElevated = Color(0xFF2B5240);
  static const Color heroDarkBorder = Color(0xFF3A6652);
  static const Color heroInk = Color(0xFFFFFFFF);
  static const Color heroMuted = Color(0xFFDCE8DF);

  // Accents & semantic colors
  static const Color bronze = Color(0xFF52765E);
  static const Color bronzeDark = Color(0xFF224234);
  static const Color bronzeSoft = Color(0xFFE4ECE5);

  static const Color sage = Color(0xFF52765E);
  static const Color sageSoft = Color(0xFFE4ECE5);
  static const Color sageDark = Color(0xFF20382C);

  // Meaningful safety/error and warning indicators preserved distinctly.
  static const Color errorWarm = Color(0xFF9B2C2C);
  static const Color errorWarmSoft = Color(0xFFFDECEC);
  static const Color errorWarmDark = Color(0xFF5E1616);

  static const Color warningAmber = Color(0xFF8A5300);
  static const Color warningAmberSoft = Color(0xFFFFF6E5);

  // Optional dark mode forest counterparts (no dark brown or harsh black)
  static const Color darkBackground = Color(0xFF101A15);
  static const Color darkSurface = Color(0xFF16241D);
  static const Color darkCard = Color(0xFF1D2F26);
  static const Color darkBorder = Color(0xFF2E4539);
  static const Color darkInk = Color(0xFFF3F7F4);
  static const Color darkMuted = Color(0xFFC2D4C8);
  static const Color darkSage = Color(0xFF9CC5A8);
  static const Color darkSageSoft = Color(0xFF1E3629);
  static const Color darkError = Color(0xFFF4A3A3);
  static const Color darkErrorSoft = Color(0xFF471F1F);

  // Sensory-friendly calmer light green tones
  static const Color sensoryIvory = Color(0xFFF4F6F1);
  static const Color sensoryCream = Color(0xFFE4ECE5);
  static const Color sensoryCard = Color(0xFFFAFBF9);
  static const Color sensoryBorder = Color(0xFFCFD9CF);
}
