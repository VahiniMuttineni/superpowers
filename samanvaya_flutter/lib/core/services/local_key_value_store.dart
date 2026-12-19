import 'package:shared_preferences/shared_preferences.dart';

/// Minimal string key-value storage contract used by Serverpod-backed shared
/// services for offline caching.
///
/// Only non-sensitive application data (accessibility preferences, AAC quick
/// phrases, and basic display metadata) may be stored here. Never persist
/// passwords, authentication tokens, or precise location history.
abstract interface class LocalKeyValueStore {
  Future<String?> readString(String key);
  Future<void> writeString(String key, String value);
  Future<void> remove(String key);
}

/// [LocalKeyValueStore] backed by `shared_preferences`'s [SharedPreferencesAsync].
class SharedPreferencesKeyValueStore implements LocalKeyValueStore {
  SharedPreferencesKeyValueStore({SharedPreferencesAsync? preferences})
    // ignore: prefer_initializing_formals
    : _preferences = preferences;

  SharedPreferencesAsync? _preferences;

  SharedPreferencesAsync get _instance =>
      _preferences ??= SharedPreferencesAsync();

  @override
  Future<String?> readString(String key) => _instance.getString(key);

  @override
  Future<void> writeString(String key, String value) =>
      _instance.setString(key, value);

  @override
  Future<void> remove(String key) => _instance.remove(key);
}

/// In-memory [LocalKeyValueStore] for unit/widget tests without platform
/// channels.
class InMemoryKeyValueStore implements LocalKeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? initialValues])
    : _data = Map<String, String>.of(initialValues ?? const {});

  final Map<String, String> _data;

  /// Read-only snapshot of stored entries for assertions in tests.
  Map<String, String> get entries => Map<String, String>.unmodifiable(_data);

  @override
  Future<String?> readString(String key) async => _data[key];

  @override
  Future<void> writeString(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _data.remove(key);
  }
}
