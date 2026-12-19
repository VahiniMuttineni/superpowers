import 'package:flutter/foundation.dart';

import '../models/sign_avatar_playback_state.dart';
import '../models/sign_token.dart';

/// Exclusive Member 3 virtual 3D human avatar playback contract (Section 6.5
/// of `docs/api_contracts.md`).
abstract interface class SignAvatarService {
  List<String> get supportedVocabulary;

  ValueListenable<SignAvatarPlaybackState> get playbackState;

  Future<void> preloadAssets();

  Future<void> playSequence(List<SignToken> tokens);

  Future<void> pause();

  Future<void> resume();

  Future<void> stop();

  Future<void> dispose();
}
