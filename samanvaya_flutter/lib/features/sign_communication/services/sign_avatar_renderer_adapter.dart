import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/isl_animation_clip.dart';

/// Package-independent abstraction over the Three.js / WebGL avatar renderer.
///
/// Allows [KeyframedSignAvatarService] to execute sequential playback, neutral
/// pose resets, pause/resume/stop, and accessible error fallbacks without
/// coupling tests to a live WebView or WebGL context.
abstract interface class SignAvatarRendererAdapter {
  bool get isReady;

  /// Increments when the underlying platform renderer view is registered or
  /// replaced so host widgets rebuild and attach it immediately.
  ValueListenable<int> get viewRevision;

  /// Optional platform widget hosting the live 3D WebView/WebGL canvas.
  /// Returns `null` in headless tests or when no native WebView is mounted.
  Widget? buildView({Key? key});

  /// Initializes the Three.js renderer, validates [avatarAssetPath], loads
  /// the GLB avatar, and applies [defaultPose].
  Future<void> initialize({
    required String avatarAssetPath,
    required IslAnimationClip defaultPose,
  });

  /// Plays [clip] completely from its current neutral pose.
  ///
  /// Implementations must honor [pause], [resume], and [stop] cleanly and
  /// apply gentler pacing when [reduceMotion] is `true`.
  Future<void> playClip(IslAnimationClip clip, {bool reduceMotion = false});

  /// Resets the avatar skeleton back to [defaultPose] between signs.
  Future<void> resetToNeutral(IslAnimationClip defaultPose);

  Future<void> pause();

  Future<void> resume();

  Future<void> stop();

  Future<void> setHighContrast(bool enabled);

  Future<void> setReduceMotion(bool enabled);

  Future<void> setPlaybackSpeed(double speed);

  Future<void> dispose();
}
