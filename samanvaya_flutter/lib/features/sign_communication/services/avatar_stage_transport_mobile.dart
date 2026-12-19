import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'avatar_bridge_protocol.dart';
import 'avatar_stage_transport.dart';

AvatarStageTransport createTransport() => MobileAvatarStageTransport();

/// Android / iOS / macOS transport using `webview_flutter` (`4.13.1`).
///
/// Guards `WebViewPlatform.instance == null` so desktop targets or headless
/// tests without a platform WebView implementation emit a clean unavailable
/// event instead of throwing an assertion.
class MobileAvatarStageTransport implements AvatarStageTransport {
  final StreamController<AvatarStageEvent> _events =
      StreamController<AvatarStageEvent>.broadcast();
  final ValueNotifier<int> _viewRevision = ValueNotifier<int>(0);

  WebViewController? _controller;
  bool _disposed = false;

  @override
  bool get isSupported => WebViewPlatform.instance != null;

  @override
  ValueListenable<int> get viewRevision => _viewRevision;

  @override
  Stream<AvatarStageEvent> get events => _events.stream;

  @override
  Widget? buildView({Key? key}) {
    final controller = _controller;
    if (_disposed || controller == null || WebViewPlatform.instance == null) {
      return null;
    }
    return WebViewWidget(key: key, controller: controller);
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

    if (WebViewPlatform.instance == null) {
      _emitError(
        'webview_unavailable',
        'No WebView platform implementation is registered on this target.',
      );
      return;
    }

    try {
      final pageFinished = Completer<void>();
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0x00000000))
        ..addJavaScriptChannel(
          'SamanvayaAvatarChannel',
          onMessageReceived: (JavaScriptMessage message) {
            final parsed = AvatarStageEvent.tryParse(message.message);
            if (parsed != null && !_disposed && !_events.isClosed) {
              _events.add(parsed);
            }
          },
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              if (!pageFinished.isCompleted) {
                pageFinished.complete();
              }
            },
            onWebResourceError: (WebResourceError error) {
              if (!pageFinished.isCompleted) {
                pageFinished.complete();
              }
              _emitError(
                'webview_resource_error',
                error.description,
              );
            },
          ),
        );

      final enrichedHtml = _injectVendorScripts(
        htmlContent,
        threeJsSource: threeJsSource,
        gltfLoaderSource: gltfLoaderSource,
      );

      _controller = controller;
      _viewRevision.value++;
      await controller.loadHtmlString(enrichedHtml);
      await pageFinished.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
    } catch (e) {
      _controller = null;
      _emitError('webview_init_failed', 'WebView initialization failed: $e');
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
    final controller = _controller;
    if (_disposed || controller == null) {
      return;
    }
    try {
      final escapedJson = jsonEncode(command.toJsonString());
      await controller.runJavaScript(
        'window.SamanvayaAvatarStage && window.SamanvayaAvatarStage.handleCommand($escapedJson);',
      );
    } catch (e) {
      _emitError(
        'webview_command_failed',
        'Failed to deliver "${command.type.name}" command to WebView: $e',
      );
    }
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

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _controller = null;
    if (!_events.isClosed) {
      unawaited(_events.close());
    }
  }
}
