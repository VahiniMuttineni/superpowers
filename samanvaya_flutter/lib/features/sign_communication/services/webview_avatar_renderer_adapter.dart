import 'dart:async';
import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/isl_animation_clip.dart';
import 'avatar_bone_mapper.dart';
import 'avatar_bridge_protocol.dart';
import 'avatar_stage_html.dart';
import 'avatar_stage_transport.dart';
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
    this.commandTimeout = const Duration(seconds: 10),
    this.allowTemporaryFixtureFallback = true,
    this.allowEmbeddedHtmlFallback = true,
    this.stageHtmlAssetPath = 'assets/avatar/avatar_stage.html',
    this.threeJsAssetPath = 'assets/avatar/vendor/three.min.js',
    this.gltfLoaderAssetPath = 'assets/avatar/vendor/GLTFLoader.js',
  }) : _transport = transport ?? createPlatformAvatarStageTransport();

  final AvatarStageTransport _transport;
  final AssetBundle? _assetBundle;
  final AvatarBoneMapper boneMapper;
  final Duration commandTimeout;
  final bool allowTemporaryFixtureFallback;
  final bool allowEmbeddedHtmlFallback;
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

  @override
  bool get isReady => _isReady && !_isDisposed;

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

    final avatarBytes = await _loadAvatarBytes(avatarAssetPath);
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

    if (!initCompleter.isCompleted) {
      await _transport.sendCommand(
        AvatarStageCommand(AvatarStageCommandType.init, {
          'avatarBase64': base64Encode(avatarBytes),
          'defaultPose': defaultPose.toJson(),
          'highContrast': _highContrast,
          'reduceMotion': _reduceMotion,
        }),
      );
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
      await completer.future.timeout(
        commandTimeout + Duration(milliseconds: clip.durationMs),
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
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    _isReady = false;
    _cancelPendingCompleters(
      const SignCommunicationServiceException(
        'Avatar renderer disposed.',
        isUnavailable: true,
      ),
    );
    await _transport.sendCommand(
      const AvatarStageCommand(AvatarStageCommandType.dispose),
    );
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
