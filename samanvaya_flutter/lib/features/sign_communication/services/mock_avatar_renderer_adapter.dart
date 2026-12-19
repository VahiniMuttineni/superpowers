import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../models/isl_animation_clip.dart';
import 'avatar_bone_mapper.dart';
import 'humanoid_avatar_config.dart';
import 'sign_avatar_renderer_adapter.dart';
import 'sign_communication_exceptions.dart';
import 'temporary_humanoid_glb_fixture.dart';

/// Deterministic headless/test implementation of [SignAvatarRendererAdapter].
///
/// Records every lifecycle call (`initialize`, `playClip`, `resetToNeutral`,
/// `pause`, `resume`, `stop`, `dispose`) and validates clip bone names against
/// [availableRigBones] so unit/widget tests cover sequential ordering and error
/// handling without requiring WebGL.
class MockAvatarRendererAdapter implements SignAvatarRendererAdapter {
  MockAvatarRendererAdapter({
    this.simulateInitFailure = false,
    this.simulateMissingAvatarAsset = false,
    this.simulatePlaybackFailure = false,
    this.stepDelay = Duration.zero,
    this.boneMapper = const AvatarBoneMapper(),
    Iterable<String>? availableRigBones,
    Set<String>? existingAvatarAssets,
  }) : _availableRigBones =
           availableRigBones?.toList() ?? _defaultMixamoColonRig,
       _existingAvatarAssets =
           existingAvatarAssets ??
           const {
             HumanoidAvatarAssets.realisticAvatarPath,
             TemporaryHumanoidGlbFixture.assetPath,
             'assets/avatar/humanoid_open_avatar.glb',
           };

  /// Standard Mixamo-style colon-prefixed bones matching `ybot.glb` / open rigs.
  static final List<String> _defaultMixamoColonRig = List.unmodifiable([
    for (final bone in AvatarBoneMapper.knownAnimationBones)
      bone.replaceFirst('mixamorig', 'mixamorig:'),
  ]);

  final bool simulateInitFailure;
  final bool simulateMissingAvatarAsset;
  final bool simulatePlaybackFailure;
  final Duration stepDelay;
  final AvatarBoneMapper boneMapper;
  final List<String> _availableRigBones;
  final Set<String> _existingAvatarAssets;

  final List<String> callLog = [];
  final List<String> playedClipIds = [];

  bool _isReady = false;
  bool _isPaused = false;
  bool _isDisposed = false;
  bool _highContrast = false;
  bool _reduceMotion = false;
  double _playbackSpeed = 1.0;
  int _activeRunId = 0;
  Completer<void>? _pauseCompleter;

  final ValueNotifier<int> _viewRevision = ValueNotifier<int>(0);

  @override
  bool get isReady => _isReady && !_isDisposed;

  @override
  ValueListenable<int> get viewRevision => _viewRevision;

  @override
  Widget? buildView({Key? key}) => null;
  bool get isDisposed => _isDisposed;
  bool get isPaused => _isPaused;
  bool get highContrast => _highContrast;
  bool get reduceMotion => _reduceMotion;
  double get playbackSpeed => _playbackSpeed;

  @override
  Future<void> initialize({
    required String avatarAssetPath,
    required IslAnimationClip defaultPose,
  }) async {
    if (_isDisposed) {
      throw const SignCommunicationServiceException(
        'Avatar renderer has been disposed.',
        isUnavailable: true,
      );
    }
    callLog.add('initialize:$avatarAssetPath');

    if (simulateMissingAvatarAsset ||
        !_existingAvatarAssets.contains(avatarAssetPath)) {
      _isReady = false;
      throw SignCommunicationServiceException(
        'Avatar model asset not found: "$avatarAssetPath".',
        isUnavailable: true,
      );
    }
    if (simulateInitFailure) {
      _isReady = false;
      throw const SignCommunicationServiceException(
        'WebGL / 3D avatar renderer initialization failed.',
        isUnavailable: true,
      );
    }

    final poseValidation = boneMapper.validateClipForRig(
      defaultPose,
      _availableRigBones,
    );
    if (!poseValidation.isFullyCompatible) {
      _isReady = false;
      throw SignCommunicationServiceException(
        'Default pose references unsupported bones: '
        '${poseValidation.invalidBones.join(', ')}.',
      );
    }

    _isReady = true;
    callLog.add('applyDefaultPose:${defaultPose.id}');
  }

  @override
  Future<void> playClip(
    IslAnimationClip clip, {
    bool reduceMotion = false,
  }) async {
    if (!isReady) {
      throw const SignCommunicationServiceException(
        'Avatar renderer is not initialized.',
        isUnavailable: true,
      );
    }
    if (simulatePlaybackFailure) {
      throw SignCommunicationServiceException(
        'Failed to play animation clip "${clip.id}".',
      );
    }

    final validation = boneMapper.validateClipForRig(clip, _availableRigBones);
    if (!validation.isFullyCompatible) {
      throw SignCommunicationServiceException(
        'Animation "${clip.id}" has incompatible bone(s): '
        '${validation.invalidBones.join(', ')}.',
      );
    }

    final runId = _activeRunId;
    callLog.add('playClip:${clip.id}');
    playedClipIds.add(clip.id);

    for (var i = 0; i < clip.stages.length; i++) {
      await _waitIfPaused(runId);
      if (_isDisposed || runId != _activeRunId) {
        return;
      }
      if (stepDelay > Duration.zero) {
        final scaledMs = (stepDelay.inMilliseconds / _playbackSpeed).round();
        final effectiveDelay = Duration(
          milliseconds: reduceMotion ? (scaledMs * 1.25).round() : scaledMs,
        );
        await Future<void>.delayed(effectiveDelay);
      }
      await _waitIfPaused(runId);
      if (_isDisposed || runId != _activeRunId) {
        return;
      }
    }
  }

  @override
  Future<void> resetToNeutral(IslAnimationClip defaultPose) async {
    if (_isDisposed || !_isReady) {
      return;
    }
    callLog.add('resetToNeutral:${defaultPose.id}');
  }

  @override
  Future<void> pause() async {
    if (_isDisposed) {
      return;
    }
    _isPaused = true;
    _pauseCompleter ??= Completer<void>();
    callLog.add('pause');
  }

  @override
  Future<void> resume() async {
    if (_isDisposed || !_isPaused) {
      return;
    }
    _releasePause();
    callLog.add('resume');
  }

  @override
  Future<void> stop() async {
    _activeRunId++;
    _releasePause();
    if (!_isDisposed) {
      callLog.add('stop');
    }
  }

  @override
  Future<void> setHighContrast(bool enabled) async {
    _highContrast = enabled;
    callLog.add('setHighContrast:$enabled');
  }

  @override
  Future<void> setReduceMotion(bool enabled) async {
    _reduceMotion = enabled;
    callLog.add('setReduceMotion:$enabled');
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    final clamped = speed.clamp(0.25, 2.0).toDouble();
    _playbackSpeed = clamped;
    callLog.add('setPlaybackSpeed:$clamped');
  }

  Future<void> _waitIfPaused(int runId) async {
    while (_isPaused && !_isDisposed && runId == _activeRunId) {
      final gate = _pauseCompleter ??= Completer<void>();
      await gate.future;
    }
  }

  void _releasePause() {
    _isPaused = false;
    final gate = _pauseCompleter;
    _pauseCompleter = null;
    if (gate != null && !gate.isCompleted) {
      gate.complete();
    }
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    _isReady = false;
    _activeRunId++;
    _releasePause();
    callLog.add('dispose');
  }
}
