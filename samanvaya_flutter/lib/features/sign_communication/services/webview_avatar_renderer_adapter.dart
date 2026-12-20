import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/isl_animation_clip.dart';
import 'avatar_bone_mapper.dart';
import 'avatar_bridge_protocol.dart';
import 'avatar_stage_html.dart';
import 'avatar_stage_transport.dart';
import 'humanoid_avatar_config.dart';
import 'sign_avatar_renderer_adapter.dart';
import 'sign_communication_exceptions.dart';
import 'temporary_humanoid_glb_fixture.dart';

/// Concrete WebView / WebGL Three.js renderer adapter implementing
/// [SignAvatarRendererAdapter] over [AvatarStageTransport].
class WebViewAvatarRendererAdapter implements SignAvatarRendererAdapter {
  WebViewAvatarRendererAdapter({
    AvatarStageTransport? transport,
    this._assetBundle,
    this.boneMapper = const AvatarBoneMapper(),
    this.commandTimeout = const Duration(seconds: 15),
    this.allowTemporaryFixtureFallback = true,
    this.allowEmbeddedHtmlFallback = true,
    this.inlineBase64ThresholdBytes = 256 * 1024,
    this.avatarChunkSizeBytes = 96 * 1024,
    this.avatarUrl,
    this.stageHtmlAssetPath = HumanoidAvatarAssets.stageHtmlAssetPath,
    this.threeJsAssetPath = HumanoidAvatarAssets.threeJsAssetPath,
    this.gltfLoaderAssetPath = HumanoidAvatarAssets.gltfLoaderAssetPath,
  }) : _transport = transport ?? createPlatformAvatarStageTransport();

  final AvatarStageTransport _transport;
  final AssetBundle? _assetBundle;
  final AvatarBoneMapper boneMapper;
  final Duration commandTimeout;
  final bool allowTemporaryFixtureFallback;
  final bool allowEmbeddedHtmlFallback;
  final int inlineBase64ThresholdBytes;
  final int avatarChunkSizeBytes;
  final String? avatarUrl;
  final String stageHtmlAssetPath;
  final String threeJsAssetPath;
  final String gltfLoaderAssetPath;

  StreamSubscription<AvatarStageEvent>? _eventSubscription;
  Completer<void>? _initCompleter;
  Completer<void>? _clipCompleter;
  String? _pendingClipId;
  Completer<void>? _resetCompleter;

  bool _isReady = false;
  bool _isDisposed = false;
  bool _highContrast = false;
  bool _reduceMotion = false;
  double _playbackSpeed = 1.0;

  @override
  bool get isReady => _isReady && !_isDisposed;

  @override
  ValueListenable<int> get viewRevision => _transport.viewRevision;

  @override
  Widget? buildView({Key? key}) {
    if (_isDisposed) {
      return null;
    }
    return _transport.buildView(key: key);
  }

  @override
  Future<void> initialize({
    required String avatarAssetPath,
    required IslAnimationClip defaultPose,
  }) async {
    if (_isDisposed) {
      throw const SignCommunicationServiceException(
        'Avatar renderer adapter has been disposed.',
        isUnavailable: true,
      );
    }

    _isReady = false;
    _cancelPendingCompleters(
      const SignCommunicationServiceException(
        'Renderer re-initialized.',
        isUnavailable: true,
      ),
    );

    if (!_transport.isSupported) {
      throw const SignCommunicationServiceException(
        'Embedded 3D avatar WebView is unavailable on this platform.',
        isUnavailable: true,
      );
    }

    final resolvedAvatarUrl = avatarUrl?.trim();
    final useDirectUrl =
        resolvedAvatarUrl != null && resolvedAvatarUrl.isNotEmpty;
    final avatarBytes = useDirectUrl
        ? null
        : await _loadAvatarBytes(avatarAssetPath);
    final htmlContent = await _loadStageHtml();
    final threeJsSource = await _tryLoadOptionalTextAsset(threeJsAssetPath);
    final gltfLoaderSource = await _tryLoadOptionalTextAsset(
      gltfLoaderAssetPath,
    );

    if (_isDisposed) {
      throw const SignCommunicationServiceException(
        'Avatar renderer adapter was disposed during initialization.',
        isUnavailable: true,
      );
    }

    _ensureListening();
    final initCompleter = _initCompleter = Completer<void>();
    // Prevent unhandled zone errors if an error or disposal completes
    // `initCompleter` before `mountStage` / chunk upload finishes returning.
    initCompleter.future.ignore();

    try {
      await _transport.mountStage(
        htmlContent: htmlContent,
        threeJsSource: threeJsSource,
        gltfLoaderSource: gltfLoaderSource,
      );
    } catch (e) {
      _finishInitWithError(
        SignCommunicationServiceException(
          'Failed to mount Three.js avatar stage: $e',
          isUnavailable: true,
        ),
      );
      return initCompleter.future;
    }

    if (!initCompleter.isCompleted && !_isDisposed) {
      if (useDirectUrl) {
        await _transport.sendCommand(
          AvatarStageCommand(AvatarStageCommandType.init, {
            'avatarUrl': resolvedAvatarUrl,
            'defaultPose': defaultPose.toJson(),
            'highContrast': _highContrast,
            'reduceMotion': _reduceMotion,
            'playbackSpeed': _playbackSpeed,
          }),
        );
      } else if (avatarBytes!.length > inlineBase64ThresholdBytes) {
        await _uploadAvatarInChunks(avatarBytes, initCompleter);
        if (!initCompleter.isCompleted && !_isDisposed) {
          await _transport.sendCommand(
            AvatarStageCommand(AvatarStageCommandType.init, {
              'useUploadedAvatar': true,
              'defaultPose': defaultPose.toJson(),
              'highContrast': _highContrast,
              'reduceMotion': _reduceMotion,
              'playbackSpeed': _playbackSpeed,
            }),
          );
        }
      } else {
        await _transport.sendCommand(
          AvatarStageCommand(AvatarStageCommandType.init, {
            'avatarBase64': base64Encode(avatarBytes),
            'defaultPose': defaultPose.toJson(),
            'highContrast': _highContrast,
            'reduceMotion': _reduceMotion,
            'playbackSpeed': _playbackSpeed,
          }),
        );
      }
    }

    try {
      await initCompleter.future.timeout(commandTimeout);
      _isReady = true;
    } on TimeoutException {
      _isReady = false;
      throw const SignCommunicationServiceException(
        'Timed out waiting for Three.js avatar renderer initialization.',
        isUnavailable: true,
      );
    }
  }

  @override
  Future<void> playClip(
    IslAnimationClip clip, {
    bool reduceMotion = false,
  }) async {
    if (!isReady) {
      throw const SignCommunicationServiceException(
        'Three.js avatar renderer is not initialized.',
        isUnavailable: true,
      );
    }

    for (final bone in clip.referencedBones) {
      if (!boneMapper.isValidBoneIdentifier(bone)) {
        throw SignCommunicationServiceException(
          'Animation "${clip.id}" references invalid bone "$bone".',
        );
      }
    }

    final completer = _clipCompleter = Completer<void>();
    _pendingClipId = clip.id;

    await _transport.sendCommand(
      AvatarStageCommand(AvatarStageCommandType.playClip, {
        'clip': clip.toJson(),
        'reduceMotion': reduceMotion,
      }),
    );

    try {
      final adjustedDurationMs = (clip.durationMs / _playbackSpeed)
          .round()
          .clamp(100, 30000);
      await completer.future.timeout(
        commandTimeout + Duration(milliseconds: adjustedDurationMs),
      );
    } on TimeoutException {
      if (!completer.isCompleted) {
        completer.completeError(
          SignCommunicationServiceException(
            'Timed out waiting for animation clip "${clip.id}" to complete.',
          ),
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> resetToNeutral(IslAnimationClip defaultPose) async {
    if (_isDisposed || !_isReady) {
      return;
    }
    final completer = _resetCompleter = Completer<void>();
    await _transport.sendCommand(
      AvatarStageCommand(AvatarStageCommandType.resetToNeutral, {
        'defaultPose': defaultPose.toJson(),
      }),
    );
    await completer.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () {},
    );
  }

  @override
  Future<void> pause() async {
    if (_isDisposed || !_isReady) {
      return;
    }
    await _transport.sendCommand(
      const AvatarStageCommand(AvatarStageCommandType.pause),
    );
  }

  @override
  Future<void> resume() async {
    if (_isDisposed || !_isReady) {
      return;
    }
    await _transport.sendCommand(
      const AvatarStageCommand(AvatarStageCommandType.resume),
    );
  }

  @override
  Future<void> stop() async {
    if (_isDisposed) {
      return;
    }
    final clipCompleter = _clipCompleter;
    _clipCompleter = null;
    _pendingClipId = null;
    if (clipCompleter != null && !clipCompleter.isCompleted) {
      clipCompleter.complete();
    }
    if (_isReady) {
      await _transport.sendCommand(
        const AvatarStageCommand(AvatarStageCommandType.stop),
      );
    }
  }

  @override
  Future<void> setHighContrast(bool enabled) async {
    _highContrast = enabled;
    if (_isReady && !_isDisposed) {
      await _transport.sendCommand(
        AvatarStageCommand(AvatarStageCommandType.setHighContrast, {
          'enabled': enabled,
        }),
      );
    }
  }

  /// Optional camera framing switch (`default`, `fullBody`, `handsCloseup`).
  Future<void> setCameraView(String mode) async {
    if (_isReady && !_isDisposed) {
      await _transport.sendCommand(
        AvatarStageCommand(AvatarStageCommandType.setCameraView, {
          'mode': mode,
        }),
      );
    }
  }

  Future<void> _uploadAvatarInChunks(
    Uint8List avatarBytes,
    Completer<void> initCompleter,
  ) async {
    final chunkSize = avatarChunkSizeBytes > 0
        ? avatarChunkSizeBytes
        : 96 * 1024;
    final totalChunks = (avatarBytes.length + chunkSize - 1) ~/ chunkSize;

    await _transport.sendCommand(
      AvatarStageCommand(AvatarStageCommandType.avatarChunkStart, {
        'totalChunks': totalChunks,
        'totalBytes': avatarBytes.length,
      }),
    );

    for (var i = 0; i < totalChunks; i++) {
      if (_isDisposed || initCompleter.isCompleted) {
        return;
      }
      final start = i * chunkSize;
      final end = (start + chunkSize) < avatarBytes.length
          ? start + chunkSize
          : avatarBytes.length;
      final slice = Uint8List.sublistView(avatarBytes, start, end);
      await _transport.sendCommand(
        AvatarStageCommand(AvatarStageCommandType.avatarChunk, {
          'index': i,
          'data': base64Encode(slice),
        }),
      );
    }
  }

  @override
  Future<void> setReduceMotion(bool enabled) async {
    _reduceMotion = enabled;
    if (_isReady && !_isDisposed) {
      await _transport.sendCommand(
        AvatarStageCommand(AvatarStageCommandType.setReduceMotion, {
          'enabled': enabled,
        }),
      );
    }
  }

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    final clamped = speed.clamp(0.25, 2.0).toDouble();
    _playbackSpeed = clamped;
    if (_isReady && !_isDisposed) {
      await _transport.sendCommand(
        AvatarStageCommand(AvatarStageCommandType.setPlaybackSpeed, {
          'speed': clamped,
        }),
      );
    }
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    final wasReady = _isReady;
    _isDisposed = true;
    _isReady = false;
    _cancelPendingCompleters(
      const SignCommunicationServiceException(
        'Avatar renderer disposed.',
        isUnavailable: true,
      ),
    );
    if (wasReady) {
      await _transport.sendCommand(
        const AvatarStageCommand(AvatarStageCommandType.dispose),
      );
    }
    final sub = _eventSubscription;
    _eventSubscription = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
    await _transport.dispose();
  }

  void _ensureListening() {
    _eventSubscription ??= _transport.events.listen(_handleEvent);
  }

  void _handleEvent(AvatarStageEvent event) {
    if (_isDisposed) {
      return;
    }
    switch (event.type) {
      case AvatarStageEventType.initialized:
        if (_initCompleter != null && !_initCompleter!.isCompleted) {
          _initCompleter!.complete();
        }
      case AvatarStageEventType.clipCompleted:
        final completedId = event.clipId;
        if (_clipCompleter != null &&
            !_clipCompleter!.isCompleted &&
            (_pendingClipId == null ||
                completedId == null ||
                completedId.isEmpty ||
                completedId == _pendingClipId)) {
          _pendingClipId = null;
          _clipCompleter!.complete();
        }
      case AvatarStageEventType.resetCompleted:
        if (_resetCompleter != null && !_resetCompleter!.isCompleted) {
          _resetCompleter!.complete();
        }
      case AvatarStageEventType.error:
        final message =
            event.errorMessage ?? 'Three.js avatar renderer error occurred.';
        final isUnavailable =
            event.errorCode == 'renderer_unavailable' ||
            event.errorCode == 'webview_unavailable' ||
            event.errorCode == 'webview_mount_failed' ||
            event.errorCode == 'webgl_init_failed' ||
            event.errorCode == 'avatar_load_failed';
        final exception = SignCommunicationServiceException(
          message,
          isUnavailable: isUnavailable,
        );
        if (isUnavailable) {
          _isReady = false;
        }
        _finishInitWithError(exception);
        if (_clipCompleter != null && !_clipCompleter!.isCompleted) {
          _pendingClipId = null;
          _clipCompleter!.completeError(exception);
        }
        if (_resetCompleter != null && !_resetCompleter!.isCompleted) {
          _resetCompleter!.complete();
        }
    }
  }

  void _finishInitWithError(SignCommunicationServiceException error) {
    if (_initCompleter != null && !_initCompleter!.isCompleted) {
      _initCompleter!.completeError(error);
    }
  }

  void _cancelPendingCompleters(SignCommunicationServiceException error) {
    _finishInitWithError(error);
    if (_clipCompleter != null && !_clipCompleter!.isCompleted) {
      _pendingClipId = null;
      _clipCompleter!.complete();
    }
    if (_resetCompleter != null && !_resetCompleter!.isCompleted) {
      _resetCompleter!.complete();
    }
  }

  Future<Uint8List> _loadAvatarBytes(String avatarAssetPath) async {
    final bundle = _assetBundle ?? rootBundle;
    try {
      final data = await bundle.load(avatarAssetPath);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      if (allowTemporaryFixtureFallback &&
          avatarAssetPath == TemporaryHumanoidGlbFixture.assetPath) {
        return TemporaryHumanoidGlbFixture.buildBytes();
      }
      throw SignCommunicationServiceException(
        'Avatar model asset not found: "$avatarAssetPath".',
        isUnavailable: true,
      );
    }
  }

  Future<String> _loadStageHtml() async {
    final bundle = _assetBundle ?? rootBundle;
    try {
      return await bundle.loadString(stageHtmlAssetPath);
    } catch (_) {
      if (allowEmbeddedHtmlFallback) {
        return AvatarStageHtmlFallback.html;
      }
      throw SignCommunicationServiceException(
        'Missing Three.js HTML stage asset "$stageHtmlAssetPath".',
        isUnavailable: true,
      );
    }
  }

  Future<String?> _tryLoadOptionalTextAsset(String path) async {
    final bundle = _assetBundle ?? rootBundle;
    try {
      return await bundle.loadString(path);
    } catch (_) {
      return null;
    }
  }
}
