import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:samanvaya_client/samanvaya_client.dart' as sp;
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import 'accessibility_profile_service.dart';
import 'local_key_value_store.dart';

/// Serverpod-backed [AccessibilityProfileService] reading from Serverpod's
/// built-in `serverpod_auth_core.userProfileInfo` endpoint.
///
/// - Returns [UserDisplayProfile.guest] when unauthenticated.
/// - Caches only non-sensitive display metadata (name, email, avatar URL) per
///   authenticated user ID when a [LocalKeyValueStore] is provided.
/// - Never silently substitutes mock profiles when authenticated fetches fail.
/// - Keeps profile editing disabled (`false`) until `UserProfileEditBaseEndpoint`
///   is enabled on the backend.
class ServerpodAccessibilityProfileService
    implements AccessibilityProfileService {
  ServerpodAccessibilityProfileService({
    required Future<UserProfileModel> Function() fetchProfile,
    required String? Function() authUserIdProvider,
    LocalKeyValueStore? store,
    Listenable? authChanges,
  }) : _authUserIdProvider = authUserIdProvider,
       // ignore: prefer_initializing_formals
       _fetchProfile = fetchProfile,
       // ignore: prefer_initializing_formals
       _store = store,
       // ignore: prefer_initializing_formals
       _authChanges = authChanges,
       _activeUserId = _normalizeUserId(authUserIdProvider()) {
    _authChanges?.addListener(_onAuthChanged);
  }

  /// Convenience factory wiring the generated Serverpod [sp.Client] and its
  /// built-in [FlutterAuthSessionManager].
  factory ServerpodAccessibilityProfileService.fromClient({
    required sp.Client client,
    LocalKeyValueStore? store,
  }) {
    final auth = client.auth;
    return ServerpodAccessibilityProfileService(
      fetchProfile: () =>
          client.modules.serverpod_auth_core.userProfileInfo.get(),
      authUserIdProvider: () => auth.authInfo?.authUserId.uuid,
      store: store ?? SharedPreferencesKeyValueStore(),
      authChanges: auth.authInfoListenable,
    );
  }

  static String cacheKeyForUser(String authUserId) =>
      'samanvaya.profile.user.$authUserId.v1';

  static UserDisplayProfile profileFromModel(UserProfileModel model) {
    final fullName = _nonEmpty(model.fullName);
    final userName = _nonEmpty(model.userName);
    final email = _nonEmpty(model.email);

    return UserDisplayProfile(
      displayName: fullName ?? userName ?? email ?? 'Samanvaya User',
      email: email,
      isGuest: false,
      avatarUrl: model.imageUrl?.toString(),
    );
  }

  final Future<UserProfileModel> Function() _fetchProfile;
  final String? Function() _authUserIdProvider;
  final LocalKeyValueStore? _store;
  final Listenable? _authChanges;

  String? _activeUserId;
  int _sessionEpoch = 0;
  UserDisplayProfile? _memoryCache;
  bool _disposed = false;

  @override
  Future<UserDisplayProfile> getProfile() async {
    final userId = _normalizeUserId(_authUserIdProvider());
    if (userId == null) {
      if (_activeUserId != null) {
        _sessionEpoch++;
        _activeUserId = null;
        _memoryCache = null;
      }
      return UserDisplayProfile.guest;
    }

    if (userId != _activeUserId) {
      _sessionEpoch++;
      _activeUserId = userId;
      _memoryCache = null;
    }

    final epoch = _sessionEpoch;

    try {
      final model = await _fetchProfile();
      final profile = profileFromModel(model);
      if (!_disposed && epoch == _sessionEpoch) {
        _memoryCache = profile;
        await _writeCache(userId, profile);
      }
      return profile;
    } catch (_) {
      if (_disposed || epoch != _sessionEpoch) {
        rethrow;
      }
      final cached = _memoryCache ?? await _readCache(userId);
      if (!_disposed && epoch == _sessionEpoch && cached != null) {
        return cached;
      }
      rethrow;
    }
  }

  @override
  Future<bool> canEditProfile() async => false;

  /// Releases auth-change listener resources owned by this service.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _authChanges?.removeListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    final nextUserId = _normalizeUserId(_authUserIdProvider());
    if (nextUserId != _activeUserId) {
      _sessionEpoch++;
      _activeUserId = nextUserId;
      _memoryCache = null;
    }
  }

  Future<UserDisplayProfile?> _readCache(String userId) async {
    final store = _store;
    if (store == null) return null;
    final raw = await store.readString(cacheKeyForUser(userId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final displayName = _nonEmpty(decoded['displayName'] as String?);
      if (displayName == null) return null;
      return UserDisplayProfile(
        displayName: displayName,
        email: _nonEmpty(decoded['email'] as String?),
        isGuest: false,
        avatarUrl: _nonEmpty(decoded['avatarUrl'] as String?),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(String userId, UserDisplayProfile profile) async {
    final store = _store;
    if (store == null) return;
    await store.writeString(
      cacheKeyForUser(userId),
      jsonEncode(<String, dynamic>{
        'displayName': profile.displayName,
        if (profile.email != null) 'email': profile.email,
        if (profile.avatarUrl != null) 'avatarUrl': profile.avatarUrl,
      }),
    );
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static String? _normalizeUserId(String? userId) {
    final trimmed = userId?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
