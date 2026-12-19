import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'avatar_bridge_protocol.dart';
import 'avatar_stage_transport.dart';

AvatarStageTransport createTransport() => WebAvatarStageTransport();

/// Flutter Web transport hosting `avatar_stage.html` inside an isolated
/// `HTMLIFrameElement` via `package:web` (`1.1.1`) and `window.postMessage`.
class WebAvatarStageTransport implements AvatarStageTransport {
  static int _nextId = 0;

  final int _instanceId = ++_nextId;
  late final String _viewType = 'samanvaya-avatar-stage-$_instanceId';
  final StreamController<AvatarStageEvent> _events =
      StreamController<AvatarStageEvent>.broadcast();

  web.HTMLIFrameElement? _iframe;
  JSFunction? _messageListener;
  Completer<void>? _loadCompleter;
  bool _registered = false;
  bool _disposed = false;

  @override
  bool get isSupported => true;

  @override
  Stream<AvatarStageEvent> get events => _events.stream;

  web.HTMLIFrameElement _ensureIframe() {
    final existing = _iframe;
    if (existing != null) {
      return existing;
    }
    final iframe = web.HTMLIFrameElement()
      ..title = 'Virtual 3D ISL Sign Avatar'
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.display = 'block';
    _iframe = iframe;
    return iframe;
  }

  @override
  Widget? buildView({Key? key}) {
    if (_disposed) {
      return null;
    }
    if (!_registered) {
      ui_web.platformViewRegistry.registerViewFactory(
        _viewType,
        (int _) => _ensureIframe(),
      );
      _registered = true;
    }
    return HtmlElementView(key: key, viewType: _viewType);
  }

  @override
  Future<void> mountStage({
    required String htmlContent,
    String? threeJsSource,
    String? gltfLoaderSource,
  }) async {
    if (_disposed) {
      return;
    }

    final enrichedHtml = _injectVendorScripts(
      htmlContent,
      threeJsSource: threeJsSource,
      gltfLoaderSource: gltfLoaderSource,
    );

    _detachListener();
    final loadCompleter = _loadCompleter = Completer<void>();

    final iframe = _ensureIframe();
    void onLoad(web.Event _) {
      if (!loadCompleter.isCompleted) {
        loadCompleter.complete();
      }
    }

    iframe.addEventListener('load', onLoad.toJS);

    if (!_registered) {
      ui_web.platformViewRegistry.registerViewFactory(
        _viewType,
        (int _) => iframe,
      );
      _registered = true;
    }

    void onMessage(web.MessageEvent event) {
      if (_disposed || _iframe == null) {
        return;
      }
      // Accept messages exclusively from this instance's iframe window.
      if (event.source != _iframe!.contentWindow) {
        return;
      }
      final raw = event.data.dartify();
      final parsed = AvatarStageEvent.tryParse(raw);
      if (parsed != null && !_events.isClosed) {
        _events.add(parsed);
      }
    }

    _messageListener = onMessage.toJS;
    web.window.addEventListener('message', _messageListener);

    // Assign srcdoc AFTER registering listener; do not block mountStage() on
    // loadCompleter so HtmlElementView can attach the iframe into the DOM
    // immediately without deadlocking on an unattached element.
    iframe.srcdoc = enrichedHtml.toJS;
  }

  String _injectVendorScripts(
    String html, {
    String? threeJsSource,
    String? gltfLoaderSource,
  }) {
    if (threeJsSource == null || gltfLoaderSource == null) {
      return html;
    }
    final scripts =
        '<script>\n$threeJsSource\n</script>\n<script>\n$gltfLoaderSource\n</script>\n';
    const marker = '<!--SAMANVAYA_VENDOR_SCRIPTS-->';
    if (html.contains(marker)) {
      return html.replaceFirst(marker, scripts);
    }
    return html.replaceFirst('<script>', '$scripts<script>');
  }

  @override
  Future<void> sendCommand(AvatarStageCommand command) async {
    if (_disposed) {
      return;
    }
    final pendingLoad = _loadCompleter;
    if (pendingLoad != null && !pendingLoad.isCompleted) {
      await pendingLoad.future.timeout(
        const Duration(seconds: 6),
        onTimeout: () {},
      );
    }
    final targetWindow = _iframe?.contentWindow;
    if (targetWindow == null) {
      return;
    }
    targetWindow.postMessage(command.toJsonString().toJS, '*'.toJS);
  }

  void _detachListener() {
    if (_messageListener != null) {
      web.window.removeEventListener('message', _messageListener);
      _messageListener = null;
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _detachListener();
    _iframe = null;
    if (!_events.isClosed) {
      unawaited(_events.close());
    }
  }
}
