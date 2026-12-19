import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'announcement_service.dart';

/// Real cross-platform TTS service built on `flutter_tts: ^4.2.5`.
///
/// Works on **Chrome (Web SpeechSynthesis)**, **Android (API 26+)**, and
/// **iOS (15.0+)**. Degrades safely if the platform has no speech voices.
class NativeAnnouncementService implements AnnouncementService {
  NativeAnnouncementService({this.defaultLocale = 'en-US'});

  final String defaultLocale;
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;
  bool _disposed = false;

  @override
  bool get isSimulated => false;

  Future<void> _ensureInitialized() async {
    if (_initialized || _disposed) return;
    try {
      await _tts.setVolume(1.0);
      await _tts.setSpeechRate(kIsWeb ? 1.0 : 0.48);
      await _tts.setPitch(1.0);
      await _tts.setLanguage(defaultLocale);
    } catch (_) {
      // Some web browsers defer voice initialization until first user gesture.
    }
    _initialized = true;
  }

  @override
  Future<void> speak(
    String text, {
    bool interrupt = false,
    String? locale,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _disposed) return;
    await _ensureInitialized();
    try {
      if (locale != null && locale.trim().isNotEmpty) {
        await _tts.setLanguage(locale.trim());
      }
      if (interrupt) {
        await _tts.stop();
      }
      await _tts.speak(trimmed);
    } catch (_) {
      // Safe no-op: visual alerts and screen-reader semantics remain available.
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed) return;
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore stop failures when engine isn't active.
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await stop();
  }
}
