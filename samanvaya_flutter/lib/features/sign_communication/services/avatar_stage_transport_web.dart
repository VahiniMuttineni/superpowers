import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/foundation.dart';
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
  final ValueNotifier<int> _viewRevision = ValueNotifier<int>(0);

  web.HTMLIFrameElement? _iframe;
  JSFunction? _messageListener;
  JSFunction? _loadListener;
  Completer<void>? _loadCompleter;
  bool _stageLoaded = false;
  bool _registered = false;
  bool _disposed = false;

  @override
  bool get isSupported => true;

  @override
  ValueListenable<int> get viewRevision => _viewRevision;

  @override
  Stream<AvatarStageEvent> get events => _events.stream;

  @override
  Widget? buildView({Key? key}) {
    if (_disposed || !_registered) {
      return null;
    }
    return HtmlElementView(
      key: key ?? ValueKey<String>('samanvaya-avatar-iframe-$_instanceId'),
      viewType: _viewType,
    );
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

    _detachListeners();
    _completeLoadIfPending();
    _stageLoaded = false;
    final loadCompleter = _loadCompleter = Completer<void>();

    final iframe = web.HTMLIFrameElement()
      ..title = 'Virtual 3D ISL Sign Avatar'
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.display = 'block'
      // Keep the iframe non-interactive so mouse-wheel, trackpad, and touch
      // scroll gestures over the 3D avatar pass straight to Flutter's page.
      ..style.pointerEvents = 'none';

    void onLoad(web.Event _) {
      if (_disposed || !identical(_iframe, iframe)) {
        return;
      }
      _stageLoaded = true;
      if (!loadCompleter.isCompleted) {
        loadCompleter.complete();
      }
    }

    _loadListener = onLoad.toJS;
    iframe.addEventListener('load', _loadListener);
    _iframe = iframe;

    if (!_registered) {
      ui_web.platformViewRegistry.registerViewFactory(
        _viewType,
        (int _) => _iframe!,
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

    // Assign srcdoc AFTER attaching message/load listeners so no early event
    // is dropped, then notify host widgets so HtmlElementView attaches the
    // iframe into the DOM before awaiting `load`.
    iframe.srcdoc = enrichedHtml.toJS;
    _viewRevision.value++;

    await loadCompleter.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {},
    );

    if (_disposed) {
      return;
    }
    if (!_stageLoaded || _iframe?.contentWindow == null) {
      _emitError(
        'webview_mount_failed',
        'Avatar iframe failed to load or attach to the DOM before initialization.',
      );
    }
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
    if (!_stageLoaded && _loadCompleter != null) {
      await _loadCompleter!.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
    }
    if (_disposed) {
      return;
    }
    final targetWindow = _iframe?.contentWindow;
    if (targetWindow == null) {
      _emitError(
        'webview_command_failed',
        'Avatar iframe window is unavailable; dropped "${command.type.name}" command.',
      );
      return;
    }
    targetWindow.postMessage(command.toJsonString().toJS, '*'.toJS);
  }

  void _emitError(String code, String message) {
    if (!_disposed && !_events.isClosed) {
      _events.add(
        AvatarStageEvent(
          type: AvatarStageEventType.error,
          payload: {'code': code, 'message': message},
        ),
      );
    }
  }

  void _completeLoadIfPending() {
    final completer = _loadCompleter;
    _loadCompleter = null;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  void _detachListeners() {
    if (_messageListener != null) {
      web.window.removeEventListener('message', _messageListener);
      _messageListener = null;
    }
    if (_loadListener != null && _iframe != null) {
      _iframe!.removeEventListener('load', _loadListener);
    }
    _loadListener = null;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _completeLoadIfPending();
    _detachListeners();
    _iframe = null;
    if (!_events.isClosed) {
      unawaited(_events.close());
    }
  }
}
