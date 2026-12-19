import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/caption_segment.dart';
import 'sign_communication_exceptions.dart';
import 'speech_to_text_service.dart';

/// Deterministic in-memory mock implementation of [SpeechToTextService].
///
/// By default (when no explicit [sampleScript] is injected by a test), this
/// mock emits **no** fabricated captions and honestly reports that live speech
/// recognition is not connected yet.
class MockSpeechToTextService implements SpeechToTextService {
  MockSpeechToTextService({
    List<({String text, bool isFinal})>? sampleScript,
    this.stepDelay = const Duration(milliseconds: 550),
    this.simulateError = false,
    this.simulateUnavailable = false,
    DateTime Function()? clock,
  }) : _sampleScript = sampleScript ?? const [],
       _hasExplicitScript = sampleScript != null,
       _clock = clock ?? DateTime.now;

  final List<({String text, bool isFinal})> _sampleScript;
  final bool _hasExplicitScript;
  final Duration stepDelay;
  final bool simulateError;
  final bool simulateUnavailable;
  final DateTime Function() _clock;

  final ValueNotifier<bool> _isListening = ValueNotifier<bool>(false);
  StreamController<CaptionSegment>? _controller;
  Timer? _timer;
  bool _initialized = false;
  bool _disposed = false;
  String _activeLocale = 'en';

  @override
  ValueListenable<bool> get isListening => _isListening;

  @override
  Future<void> initialize({String? locale}) async {
    if (simulateUnavailable) {
      throw const SignCommunicationServiceException(
        'Speech recognition is unavailable on this browser or device.',
        isUnavailable: true,
      );
    }
    if (simulateError) {
      throw const SignCommunicationServiceException(
        'Microphone permission was denied. Enable microphone access to view live captions.',
      );
    }
    if (locale != null && locale.trim().isNotEmpty) {
      _activeLocale = locale.trim();
    }
    _initialized = true;
  }

  @override
  Stream<CaptionSegment> startListening({String? locale}) {
    if (_disposed) {
      return const Stream<CaptionSegment>.empty();
    }
    if (simulateUnavailable) {
      return Stream<CaptionSegment>.error(
        const SignCommunicationServiceException(
          'Speech recognition is unavailable on this browser or device.',
          isUnavailable: true,
        ),
      );
    }
    if (simulateError) {
      return Stream<CaptionSegment>.error(
        const SignCommunicationServiceException(
          'Microphone permission was denied. Enable microphone access to view live captions.',
        ),
      );
    }
    if (!_hasExplicitScript) {
      return Stream<CaptionSegment>.error(
        const SignCommunicationServiceException(
          'Live speech-to-text is not connected yet (mock/demo mode). '
          'No captions are fabricated — connect a speech recognition engine to transcribe real audio.',
          isUnavailable: true,
        ),
      );
    }

    _cleanupActiveStream();
    final effectiveLocale = (locale != null && locale.trim().isNotEmpty)
        ? locale.trim()
        : _activeLocale;
    _initialized = true;

    final controller = StreamController<CaptionSegment>();
    _controller = controller;
    _isListening.value = true;

    var index = 0;

    void emitNext() {
      if (_disposed || controller.isClosed || !_isListening.value) {
        return;
      }
      if (_sampleScript.isEmpty) {
        // Explicit empty script stays open cleanly with zero captions emitted.
        return;
      }
      if (index >= _sampleScript.length) {
        unawaited(stopListening());
        return;
      }
      final step = _sampleScript[index++];
      controller.add(
        CaptionSegment(
          text: step.text,
          isFinal: step.isFinal,
          locale: effectiveLocale,
          timestamp: _clock(),
        ),
      );
      if (index >= _sampleScript.length) {
        unawaited(stopListening());
        return;
      }
      if (stepDelay == Duration.zero) {
        scheduleMicrotask(emitNext);
      } else {
        _timer = Timer(stepDelay, emitNext);
      }
    }

    controller.onListen = () {
      if (_sampleScript.isEmpty) {
        return;
      }
      if (stepDelay == Duration.zero) {
        scheduleMicrotask(emitNext);
      } else {
        _timer = Timer(stepDelay, emitNext);
      }
    };
    controller.onCancel = () {
      _cleanupActiveStream();
    };

    return controller.stream;
  }

  @override
  Future<void> stopListening() async {
    _cleanupActiveStream();
  }

  bool get isInitialized => _initialized;

  void _cleanupActiveStream() {
    _timer?.cancel();
    _timer = null;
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
    _cleanupActiveStream();
    _isListening.dispose();
  }
}
