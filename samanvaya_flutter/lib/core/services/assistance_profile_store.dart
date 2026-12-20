import 'package:flutter/foundation.dart';

import '../models/assistance_profile.dart';
import 'local_key_value_store.dart';

/// Device-local controller persisting the user's chosen [AssistanceProfile]
/// without transmitting sensitive disability preferences to the backend.
class AssistanceProfileController extends ChangeNotifier {
  AssistanceProfileController({
    LocalKeyValueStore? store,
    AssistanceProfile? initialProfile,
  }) : _store = store ?? SharedPreferencesKeyValueStore(),
       _profile = initialProfile;

  /// Versioned local-only storage key.
  static const String storageKey = 'samanvaya.assistance_profile.v1';

  final LocalKeyValueStore _store;
  AssistanceProfile? _profile;
  bool _loaded = false;
  bool _disposed = false;

  AssistanceProfile? get profile => _profile;
  bool get hasProfile => _profile != null;
  bool get isLoaded => _loaded;

  /// Restores any previously selected profile from local storage.
  Future<AssistanceProfile?> load() async {
    try {
      final raw = await _store.readString(storageKey);
      _profile = AssistanceProfile.fromStorageValue(raw);
    } catch (_) {
      // Keep in-memory state if local storage is unavailable in tests/private mode.
    }
    _loaded = true;
    _safeNotify();
    return _profile;
  }

  /// Selects and saves [profile] strictly on this device without deleting any
  /// account data, preferences, or saved AAC phrases.
  Future<void> selectProfile(AssistanceProfile profile) async {
    _profile = profile;
    _loaded = true;
    _safeNotify();
    try {
      await _store.writeString(storageKey, profile.name);
    } catch (_) {
      // Preserve active in-memory selection even if storage write fails.
    }
  }

  /// Clears only the local profile choice so the user can revisit onboarding.
  /// Never deletes account data, preferences, or phrases.
  Future<void> clearProfile() async {
    _profile = null;
    _safeNotify();
    try {
      await _store.remove(storageKey);
    } catch (_) {
      // Safe no-op on storage failure.
    }
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
