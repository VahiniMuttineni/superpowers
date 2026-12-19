import 'dart:async';

import '../models/sign_recognition_result.dart';
import 'isl_vocabulary.dart';
import 'sign_communication_exceptions.dart';
import 'sign_recognition_service.dart';

/// Deterministic mock implementation of [SignRecognitionService] for limited
/// ISL gesture vocabulary.
class MockSignRecognitionService implements SignRecognitionService {
  MockSignRecognitionService({
    this._sampleSequence,
    this.confidenceThreshold = 0.65,
    this.stepDelay = const Duration(milliseconds: 650),
    this.simulateError = false,
    this.simulateUnavailable = false,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final List<SignRecognitionResult>? _sampleSequence;
  final double confidenceThreshold;
  final Duration stepDelay;
  final bool simulateError;
  final bool simulateUnavailable;
  final DateTime Function() _clock;

  StreamController<SignRecognitionResult>? _controller;
  Timer? _timer;
  bool _initialized = false;
  bool _disposed = false;

  @override
  List<String> get supportedGestures => IslVocabulary.starterRecognizedGestures;

  bool get isInitialized => _initialized;

  @override
  Future<void> initialize() async {
    if (_disposed) {
      return;
    }
    if (simulateUnavailable) {
      throw const SignCommunicationServiceException(
        'Camera hardware is unavailable in this environment.',
        isUnavailable: true,
      );
    }
    if (simulateError) {
      throw const SignCommunicationServiceException(
        'Camera permission was denied. Allow camera access to detect ISL gestures.',
      );
    }
    _initialized = true;
  }

  @override
  Stream<SignRecognitionResult> startRecognition() {
    if (_disposed) {
      return const Stream<SignRecognitionResult>.empty();
    }
    if (simulateUnavailable) {
      return Stream<SignRecognitionResult>.error(
        const SignCommunicationServiceException(
          'Camera hardware is unavailable in this environment.',
          isUnavailable: true,
        ),
      );
    }
    if (simulateError) {
      return Stream<SignRecognitionResult>.error(
        const SignCommunicationServiceException(
          'Camera permission was denied. Allow camera access to detect ISL gestures.',
        ),
      );
    }

    _cleanupActiveStream();
    _initialized = true;

    final sequence = _sampleSequence ?? _buildDefaultSequence();
    final controller = StreamController<SignRecognitionResult>();
    _controller = controller;
    var index = 0;

    void emitNext() {
      if (_disposed || controller.isClosed) {
        return;
      }
      if (index >= sequence.length) {
        unawaited(stopRecognition());
        return;
      }
      final raw = sequence[index++];
      controller.add(_applyHonestFilter(raw));
      if (index >= sequence.length) {
        unawaited(stopRecognition());
        return;
      }
      if (stepDelay == Duration.zero) {
        scheduleMicrotask(emitNext);
      } else {
        _timer = Timer(stepDelay, emitNext);
      }
    }

    controller.onListen = () {
      if (stepDelay == Duration.zero) {
        scheduleMicrotask(emitNext);
      } else {
        _timer = Timer(stepDelay, emitNext);
      }
    };
    controller.onCancel = _cleanupActiveStream;

    return controller.stream;
  }

  SignRecognitionResult _applyHonestFilter(SignRecognitionResult raw) {
    final isKnownGesture = supportedGestures.contains(raw.gloss);
    final meetsConfidence = raw.confidence >= confidenceThreshold;
    if (!raw.isSupported || !isKnownGesture || !meetsConfidence) {
      // Never fabricate translations for unsupported or low-confidence gestures.
      return raw.copyWith(text: '', isSupported: false);
    }
    return raw;
  }

  List<SignRecognitionResult> _buildDefaultSequence() {
    final now = _clock();
    return [
      SignRecognitionResult(
        gloss: 'NAMASTE',
        text: IslVocabulary.byGloss['NAMASTE']!.spokenText,
        confidence: 0.94,
        isSupported: true,
        timestamp: now,
      ),
      SignRecognitionResult(
        gloss: 'HELP',
        text: IslVocabulary.byGloss['HELP']!.spokenText,
        confidence: 0.89,
        isSupported: true,
        timestamp: now.add(const Duration(seconds: 1)),
      ),
      // Deliberate unsupported gesture example to verify honest fallback.
      SignRecognitionResult(
        gloss: 'UNKNOWN_GESTURE',
        text: '',
        confidence: 0.38,
        isSupported: false,
        timestamp: now.add(const Duration(seconds: 2)),
      ),
      SignRecognitionResult(
        gloss: 'WATER',
        text: IslVocabulary.byGloss['WATER']!.spokenText,
        confidence: 0.91,
        isSupported: true,
        timestamp: now.add(const Duration(seconds: 3)),
      ),
      SignRecognitionResult(
        gloss: 'THANK_YOU',
        text: IslVocabulary.byGloss['THANK_YOU']!.spokenText,
        confidence: 0.95,
        isSupported: true,
        timestamp: now.add(const Duration(seconds: 4)),
      ),
    ];
  }

  @override
  Future<void> stopRecognition() async {
    _cleanupActiveStream();
  }

  void _cleanupActiveStream() {
    _timer?.cancel();
    _timer = null;
    final activeController = _controller;
    _controller = null;
    if (activeController != null && !activeController.isClosed) {
      unawaited(activeController.close());
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _cleanupActiveStream();
  }
}
