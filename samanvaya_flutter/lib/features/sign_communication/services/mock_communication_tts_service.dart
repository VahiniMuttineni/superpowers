import 'package:flutter/foundation.dart';

import 'communication_tts_service.dart';
import 'sign_communication_exceptions.dart';

/// Deterministic in-memory mock implementation of [CommunicationTtsService].
class MockCommunicationTtsService implements CommunicationTtsService {
  MockCommunicationTtsService({
    this.defaultLocale = 'en',
    this.speakDelay = Duration.zero,
    this.simulateUnavailable = false,
    this.simulateError = false,
  });

  final String defaultLocale;
  final Duration speakDelay;
  final bool simulateUnavailable;
  final bool simulateError;

  final List<({String text, String locale})> _spokenUtterances = [];
  final ValueNotifier<bool> _isSpeaking = ValueNotifier<bool>(false);
  int _speakRunId = 0;
  bool _disposed = false;

  ValueListenable<bool> get isSpeaking => _isSpeaking;

  List<({String text, String locale})> get spokenUtterances =>
      List.unmodifiable(_spokenUtterances);

  String? get lastSpokenText =>
      _spokenUtterances.isEmpty ? null : _spokenUtterances.last.text;

  String? get lastLocale =>
      _spokenUtterances.isEmpty ? null : _spokenUtterances.last.locale;

  void clearRecorded() {
    _spokenUtterances.clear();
  }

  @override
  Future<void> speak(String text, {String? locale}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    if (simulateUnavailable) {
      throw const SignCommunicationServiceException(
        'Text-to-speech voice is unavailable on this device.',
        isUnavailable: true,
      );
    }
    if (simulateError) {
      throw const SignCommunicationServiceException(
        'Unable to play spoken audio right now.',
      );
    }

    final resolvedLocale = (locale != null && locale.trim().isNotEmpty)
        ? locale.trim()
        : defaultLocale;

    final runId = ++_speakRunId;
    if (!_disposed) {
      _isSpeaking.value = true;
    }
    _spokenUtterances.add((text: trimmed, locale: resolvedLocale));

    if (speakDelay > Duration.zero) {
      await Future<void>.delayed(speakDelay);
    }
    if (!_disposed && runId == _speakRunId) {
      _isSpeaking.value = false;
    }
  }

  @override
  Future<void> stop() async {
    _speakRunId++;
    if (!_disposed) {
      _isSpeaking.value = false;
    }
  }

  void dispose() {
    _disposed = true;
    _speakRunId++;
    _isSpeaking.dispose();
  }
}
