import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'avatar_bridge_protocol.dart';
import 'avatar_stage_transport_stub.dart'
    if (dart.library.js_interop) 'avatar_stage_transport_web.dart'
    if (dart.library.io) 'avatar_stage_transport_mobile.dart'
    as platform;

/// Bidirectional transport hosting the Three.js HTML stage across Flutter Web
/// (`package:web` iframe) and mobile/macOS (`webview_flutter`).
abstract interface class AvatarStageTransport {
  bool get isSupported;

  /// Increments when the platform view widget is registered or replaced so
  /// host widgets rebuild and attach the view to the tree before commands run.
  ValueListenable<int> get viewRevision;

  Stream<AvatarStageEvent> get events;

  Widget? buildView({Key? key});

  Future<void> mountStage({
    required String htmlContent,
    String? threeJsSource,
    String? gltfLoaderSource,
  });

  Future<void> sendCommand(AvatarStageCommand command);

  Future<void> dispose();
}

/// Creates the appropriate platform [AvatarStageTransport].
AvatarStageTransport createPlatformAvatarStageTransport() =>
    platform.createTransport();
