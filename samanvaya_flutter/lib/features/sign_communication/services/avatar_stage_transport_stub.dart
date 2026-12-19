import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'avatar_bridge_protocol.dart';
import 'avatar_stage_transport.dart';

AvatarStageTransport createTransport() => _StubAvatarStageTransport();

class _StubAvatarStageTransport implements AvatarStageTransport {
  static final ValueNotifier<int> _noView = ValueNotifier<int>(0);
  final StreamController<AvatarStageEvent> _events =
      StreamController<AvatarStageEvent>.broadcast();

  @override
  bool get isSupported => false;

  @override
  ValueListenable<int> get viewRevision => _noView;

  @override
  Stream<AvatarStageEvent> get events => _events.stream;

  @override
  Widget? buildView({Key? key}) => null;

  @override
  Future<void> mountStage({
    required String htmlContent,
    String? threeJsSource,
    String? gltfLoaderSource,
  }) async {
    if (!_events.isClosed) {
      _events.add(
        const AvatarStageEvent(
          type: AvatarStageEventType.error,
          payload: {
            'code': 'webview_unavailable',
            'message':
                'Embedded 3D avatar renderer is unavailable on this platform.',
          },
        ),
      );
    }
  }

  @override
  Future<void> sendCommand(AvatarStageCommand command) async {}

  @override
  Future<void> dispose() async {
    if (!_events.isClosed) {
      unawaited(_events.close());
    }
  }
}
