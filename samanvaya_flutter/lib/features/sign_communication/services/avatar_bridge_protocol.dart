import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Commands sent from Flutter Dart to the Three.js HTML avatar stage.
enum AvatarStageCommandType {
  avatarChunkStart,
  avatarChunk,
  init,
  playClip,
  resetToNeutral,
  pause,
  resume,
  stop,
  setHighContrast,
  setReduceMotion,
  setPlaybackSpeed,
  setCameraView,
  dispose,
}

/// Serialized bridge command sent over `postMessage` or `runJavaScript`.
@immutable
class AvatarStageCommand {
  const AvatarStageCommand(
    this.type, [
    this.payload = const <String, dynamic>{},
  ]);

  final AvatarStageCommandType type;
  final Map<String, dynamic> payload;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'type': type.name,
    'payload': payload,
  };

  String toJsonString() => jsonEncode(toJson());
}

/// Events emitted from the Three.js HTML avatar stage back to Flutter Dart.
enum AvatarStageEventType {
  initialized,
  clipCompleted,
  resetCompleted,
  error,
}

/// Parsed bridge event received from the WebView / Web iframe.
@immutable
class AvatarStageEvent {
  const AvatarStageEvent({
    required this.type,
    this.payload = const <String, dynamic>{},
  });

  final AvatarStageEventType type;
  final Map<String, dynamic> payload;

  String? get errorCode => payload['code'] as String?;
  String? get errorMessage => payload['message'] as String?;
  String? get clipId => payload['clipId'] as String?;

  /// Safely parses raw JSON strings from JS channels or `window.postMessage`.
  /// Returns `null` if the payload does not belong to the avatar stage schema.
  static AvatarStageEvent? tryParse(Object? raw) {
    try {
      final decoded = raw is String ? jsonDecode(raw) : raw;
      if (decoded is! Map) {
        return null;
      }
      final rawType = decoded['type'];
      if (rawType is! String) {
        return null;
      }
      final type = switch (rawType) {
        'initialized' => AvatarStageEventType.initialized,
        'clipCompleted' => AvatarStageEventType.clipCompleted,
        'resetCompleted' => AvatarStageEventType.resetCompleted,
        'error' => AvatarStageEventType.error,
        _ => null,
      };
      if (type == null) {
        return null;
      }
      final rawPayload = decoded['payload'];
      final payload = rawPayload is Map
          ? rawPayload.map(
              (key, value) => MapEntry(key.toString(), value),
            )
          : const <String, dynamic>{};
      return AvatarStageEvent(
        type: type,
        payload: Map<String, dynamic>.unmodifiable(payload),
      );
    } catch (_) {
      return null;
    }
  }
}
