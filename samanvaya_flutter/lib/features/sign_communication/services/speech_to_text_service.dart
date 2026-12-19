import 'package:flutter/foundation.dart';

import '../models/caption_segment.dart';

/// Local speech-to-text contract for live captions (Section 6.1 of
/// `docs/api_contracts.md`).
///
/// Implementations must keep audio and caption streams strictly ephemeral in
/// memory and never persist transcripts by default.
abstract interface class SpeechToTextService {
  ValueListenable<bool> get isListening;

  Future<void> initialize({String? locale});

  Stream<CaptionSegment> startListening({String? locale});

  Future<void> stopListening();
}
