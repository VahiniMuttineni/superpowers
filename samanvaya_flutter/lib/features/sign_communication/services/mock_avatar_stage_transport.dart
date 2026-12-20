import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'avatar_bridge_protocol.dart';
import 'avatar_stage_transport.dart';

/// Deterministic mock implementation of [AvatarStageTransport] for testing
/// JS command delivery, readiness, clip completion, errors, and disposal.
class MockAvatarStageTransport implements AvatarStageTransport {
  MockAvatarStageTransport({
    this.simulateInitError = false,
    this.simulateMissingModelError = false,
    this.simulatePlaybackError = false,
    this.simulateMountCrash = false,
    this.clipCompletionDelay = Duration.zero,
    this.provideFakeWidget = false,
  });

  final bool simulateInitError;
  final bool simulateMissingModelError;
  final bool simulatePlaybackError;
  final bool simulateMountCrash;
  final Duration clipCompletionDelay;
  final bool provideFakeWidget;

  final StreamController<AvatarStageEvent> _events =
      StreamController<AvatarStageEvent>.broadcast();
  final ValueNotifier<int> _viewRevision = ValueNotifier<int>(0);

  final List<AvatarStageCommand> sentCommands = [];
  bool mounted = false;
  bool disposed = false;
  String? mountedHtml;
  String? mountedThreeJsSource;
  String? mountedGltfLoaderSource;

  @override
  bool get isSupported => true;

  @override
  ValueListenable<int> get viewRevision => _viewRevision;

  @override
  Stream<AvatarStageEvent> get events => _events.stream;

  @override
  Widget? buildView({Key? key}) {
    if (disposed || !mounted || !provideFakeWidget) {
      return null;
    }
    return SizedBox(
      key: key ?? const ValueKey<String>('mock-avatar-stage-view'),
      height: 200,
      width: double.infinity,
    );
  }

  @override
  Future<void> mountStage({
    required String htmlContent,
    String? threeJsSource,
    String? gltfLoaderSource,
  }) async {
    if (disposed) {
      throw StateError('Transport disposed');
    }
    if (simulateMountCrash) {
      throw StateError('Simulated WebView mount crash');
    }
    mounted = true;
    mountedHtml = htmlContent;
    mountedThreeJsSource = threeJsSource;
    mountedGltfLoaderSource = gltfLoaderSource;
    _viewRevision.value++;
  }

  @override
  Future<void> sendCommand(AvatarStageCommand command) async {
    if (disposed) {
      return;
    }
    sentCommands.add(command);

    switch (command.type) {
      case AvatarStageCommandType.avatarChunkStart:
      case AvatarStageCommandType.avatarChunk:
      case AvatarStageCommandType.setPlaybackSpeed:
      case AvatarStageCommandType.setCameraView:
        break;
      case AvatarStageCommandType.init:
        scheduleMicrotask(() {
          if (disposed || _events.isClosed) return;
          if (simulateMissingModelError) {
            _events.add(
              const AvatarStageEvent(
                type: AvatarStageEventType.error,
                payload: {
                  'code': 'avatar_load_failed',
                  'message': 'Avatar GLB could not be parsed or loaded.',
                },
              ),
            );
          } else if (simulateInitError) {
            _events.add(
              const AvatarStageEvent(
                type: AvatarStageEventType.error,
                payload: {
                  'code': 'webgl_init_failed',
                  'message': 'WebGL context creation failed.',
                },
              ),
            );
          } else {
            _events.add(
              const AvatarStageEvent(
                type: AvatarStageEventType.initialized,
                payload: {'mappedBones': 37, 'missingBones': 0},
              ),
            );
          }
        });
      case AvatarStageCommandType.playClip:
        final rawClip = command.payload['clip'];
        final clipId = rawClip is Map ? (rawClip['id'] as String? ?? '') : '';
        Future<void>.delayed(clipCompletionDelay, () {
          if (disposed || _events.isClosed) return;
          if (simulatePlaybackError) {
            _events.add(
              AvatarStageEvent(
                type: AvatarStageEventType.error,
                payload: {
                  'code': 'playback_failed',
                  'message': 'Error playing clip $clipId.',
                },
              ),
            );
          } else {
            _events.add(
              AvatarStageEvent(
                type: AvatarStageEventType.clipCompleted,
                payload: {'clipId': clipId},
              ),
            );
          }
        });
      case AvatarStageCommandType.resetToNeutral:
        scheduleMicrotask(() {
          if (!disposed && !_events.isClosed) {
            _events.add(
              const AvatarStageEvent(
                type: AvatarStageEventType.resetCompleted,
              ),
            );
          }
        });
      case AvatarStageCommandType.pause:
      case AvatarStageCommandType.resume:
      case AvatarStageCommandType.stop:
      case AvatarStageCommandType.setHighContrast:
      case AvatarStageCommandType.setReduceMotion:
      case AvatarStageCommandType.dispose:
        break;
    }
  }

  /// Helper for tests to inject raw JS strings and verify protocol parsing.
  void emitRawJsMessage(String rawJson) {
    final parsed = AvatarStageEvent.tryParse(rawJson);
    if (parsed != null && !disposed && !_events.isClosed) {
      _events.add(parsed);
    }
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    mounted = false;
    if (!_events.isClosed) {
      unawaited(_events.close());
    }
  }
}
