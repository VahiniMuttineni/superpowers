import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import '../models/caption_segment.dart';
import 'sign_communication_exceptions.dart';
import 'speech_to_text_service.dart';

SpeechToTextService createDefaultSpeechToTextService() =>
    WebSpeechToTextService();

void disposeSpeechToTextService(SpeechToTextService service) {
  if (service is WebSpeechToTextService) {
    service.dispose();
  }
}

/// Browser Web Speech API (`SpeechRecognition` / `webkitSpeechRecognition`)
/// implementation of [SpeechToTextService] using `dart:js_interop`.
///
/// Requires zero extra packages or native manifests, prompts the browser for
/// microphone permission when listening starts, keeps all transcripts strictly
/// ephemeral in memory, and never fabricates captions when unsupported.
class WebSpeechToTextService implements SpeechToTextService {
  WebSpeechToTextService({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final ValueNotifier<bool> _isListening = ValueNotifier<bool>(false);

  JSObject? _recognition;
  StreamController<CaptionSegment>? _controller;
  bool _userRequestedStop = false;
  bool _disposed = false;
  String _activeLocale = 'en-IN';

  @override
  ValueListenable<bool> get isListening => _isListening;

  JSFunction? _resolveConstructor() {
    final win = web.window as JSObject;
    final standard = win['SpeechRecognition'];
    if (standard != null && standard.typeofEquals('function')) {
      return standard as JSFunction;
    }
    final prefixed = win['webkitSpeechRecognition'];
    if (prefixed != null && prefixed.typeofEquals('function')) {
      return prefixed as JSFunction;
    }
    return null;
  }

  /// Whether this browser exposes Web Speech API recognition.
  bool get isSupported => _resolveConstructor() != null;

  @override
  Future<void> initialize({String? locale}) async {
    if (!isSupported) {
      throw const SignCommunicationServiceException(
        'Browser speech recognition is unavailable in this browser. '
        'Open in Chrome or Edge to use live microphone captions.',
        isUnavailable: true,
      );
    }
    if (locale != null && locale.trim().isNotEmpty) {
      _activeLocale = _normalizeLocale(locale.trim());
    }
  }

  String _normalizeLocale(String raw) {
    if (raw == 'en') {
      return 'en-IN';
    }
    return raw;
  }

  @override
  Stream<CaptionSegment> startListening({String? locale}) {
    if (_disposed) {
      return const Stream<CaptionSegment>.empty();
    }
    final ctor = _resolveConstructor();
    if (ctor == null) {
      return Stream<CaptionSegment>.error(
        const SignCommunicationServiceException(
          'Browser speech recognition is unavailable in this browser. '
          'Open in Chrome or Edge to use live microphone captions.',
          isUnavailable: true,
        ),
      );
    }

    _cleanup();
    _userRequestedStop = false;
    final effectiveLocale = (locale != null && locale.trim().isNotEmpty)
        ? _normalizeLocale(locale.trim())
        : _activeLocale;
    _activeLocale = effectiveLocale;

    final controller = StreamController<CaptionSegment>();
    _controller = controller;

    final recognition = ctor.callAsConstructor<JSObject>();
    recognition['continuous'] = true.toJS;
    recognition['interimResults'] = true.toJS;
    recognition['lang'] = effectiveLocale.toJS;
    _recognition = recognition;

    void onStart(JSAny? _) {
      if (!_disposed && identical(_recognition, recognition)) {
        _isListening.value = true;
      }
    }

    void onResult(JSAny? rawEvent) {
      if (_disposed ||
          controller.isClosed ||
          !identical(_recognition, recognition) ||
          rawEvent == null) {
        return;
      }
      try {
        final event = rawEvent as JSObject;
        final results = event['results'] as JSObject?;
        if (results == null) {
          return;
        }
        final lengthVal = results['length'];
        final length = (lengthVal as JSNumber?)?.toDartInt ?? 0;
        final startIdx = (event['resultIndex'] as JSNumber?)?.toDartInt ?? 0;
        final interimParts = <String>[];

        for (var i = startIdx; i < length; i++) {
          final result = results['$i'] as JSObject?;
          if (result == null) {
            continue;
          }
          final firstAlt = result['0'] as JSObject?;
          if (firstAlt == null) {
            continue;
          }
          final transcript =
              (firstAlt['transcript'] as JSString?)?.toDart.trim() ?? '';
          if (transcript.isEmpty) {
            continue;
          }
          final isFinal = (result['isFinal'] as JSBoolean?)?.toDart ?? false;
          if (isFinal) {
            controller.add(
              CaptionSegment(
                text: transcript,
                isFinal: true,
                locale: effectiveLocale,
                timestamp: _clock(),
              ),
            );
          } else {
            interimParts.add(transcript);
          }
        }

        if (interimParts.isNotEmpty) {
          controller.add(
            CaptionSegment(
              text: interimParts.join(' '),
              isFinal: false,
              locale: effectiveLocale,
              timestamp: _clock(),
            ),
          );
        }
      } catch (e) {
        if (!controller.isClosed) {
          controller.addError(
            SignCommunicationServiceException(
              'Failed to read speech recognition result: $e',
            ),
          );
        }
      }
    }

    void onError(JSAny? rawEvent) {
      if (_disposed ||
          controller.isClosed ||
          !identical(_recognition, recognition)) {
        return;
      }
      final code = rawEvent != null
          ? ((rawEvent as JSObject)['error'] as JSString?)?.toDart ?? ''
          : '';
      // `no-speech` and user-triggered `aborted` are benign pauses.
      if (code == 'no-speech' || (_userRequestedStop && code == 'aborted')) {
        return;
      }
      final (message, unavailable) = switch (code) {
        'not-allowed' || 'service-not-allowed' => (
          'Microphone permission was denied by the browser. Allow microphone access and tap Start Listening again.',
          false,
        ),
        'audio-capture' => (
          'No microphone was detected. Connect or enable a microphone to use live captions.',
          true,
        ),
        'network' => (
          'Browser speech recognition could not reach its transcription service. Check your internet connection.',
          true,
        ),
        _ => (
          'Speech recognition stopped with an error${code.isNotEmpty ? ' ($code)' : ''}.',
          false,
        ),
      };
      controller.addError(
        SignCommunicationServiceException(message, isUnavailable: unavailable),
      );
      _cleanup();
    }

    void onEnd(JSAny? _) {
      if (_disposed || !identical(_recognition, recognition)) {
        return;
      }
      _isListening.value = false;
      if (!_userRequestedStop && !controller.isClosed) {
        _cleanup();
      }
    }

    recognition['onstart'] = onStart.toJS;
    recognition['onresult'] = onResult.toJS;
    recognition['onerror'] = onError.toJS;
    recognition['onend'] = onEnd.toJS;

    controller.onListen = () {
      if (_disposed || !identical(_recognition, recognition)) {
        return;
      }
      try {
        // Requesting microphone via start() triggers the browser's native
        // permission prompt directly inside Chrome / Edge.
        recognition.callMethod<JSAny?>('start'.toJS);
      } catch (e) {
        if (!controller.isClosed) {
          controller.addError(
            SignCommunicationServiceException(
              'Unable to start browser speech recognition: $e',
              isUnavailable: true,
            ),
          );
        }
        _cleanup();
      }
    };
    controller.onCancel = () {
      _userRequestedStop = true;
      _cleanup();
    };

    return controller.stream;
  }

  @override
  Future<void> stopListening() async {
    _userRequestedStop = true;
    _cleanup();
  }

  void _cleanup() {
    final rec = _recognition;
    _recognition = null;
    if (rec != null) {
      rec['onstart'] = null;
      rec['onresult'] = null;
      rec['onerror'] = null;
      rec['onend'] = null;
      try {
        rec.callMethod<JSAny?>('stop'.toJS);
      } catch (_) {}
    }
    if (!_disposed && _isListening.value) {
      _isListening.value = false;
    }
    final activeController = _controller;
    _controller = null;
    if (activeController != null && !activeController.isClosed) {
      unawaited(activeController.close());
    }
  }

  void dispose() {
    _disposed = true;
    _userRequestedStop = true;
    _cleanup();
    _isListening.dispose();
  }
}
