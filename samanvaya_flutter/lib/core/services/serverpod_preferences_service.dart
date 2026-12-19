import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:samanvaya_client/samanvaya_client.dart' as sp;
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import 'local_key_value_store.dart';
import 'preferences_service.dart';

/// Thin RPC gateway over `client.userPreferences` so [ServerpodPreferencesService]
/// can be unit-tested deterministically without network sockets.
abstract interface class UserPreferencesGateway {
  Future<sp.UserPreferences> getMyPreferences();
  Future<sp.UserPreferencesSaveResult> saveMyPreferences(
    sp.UserPreferencesInput input,
    int? expectedVersion,
  );
  Future<sp.UserPreferencesSaveResult> resetMyPreferences(int? expectedVersion);
}

/// Production [UserPreferencesGateway] forwarding calls to the generated
/// Serverpod [sp.Client].
class ClientUserPreferencesGateway implements UserPreferencesGateway {
  const ClientUserPreferencesGateway(this._client);

  final sp.Client _client;

  @override
  Future<sp.UserPreferences> getMyPreferences() =>
      _client.userPreferences.getMyPreferences();

  @override
  Future<sp.UserPreferencesSaveResult> saveMyPreferences(
    sp.UserPreferencesInput input,
    int? expectedVersion,
  ) => _client.userPreferences.saveMyPreferences(input, expectedVersion);

  @override
  Future<sp.UserPreferencesSaveResult> resetMyPreferences(
    int? expectedVersion,
  ) => _client.userPreferences.resetMyPreferences(expectedVersion);
}

/// Serverpod-backed, offline-first implementation of [PreferencesService].
///
/// - Persists cached accessibility preferences per authenticated user ID (or
///   under a dedicated guest key when signed out) in [LocalKeyValueStore].
/// - Keeps guest preferences strictly separate from authenticated accounts
///   (never automatically transfers guest edits on sign-in).
/// - Never stores passwords, authentication tokens, or location history.
/// - Preserves unsynced local edits (`isDirty: true`) across network failures,
///   optimistic-concurrency conflicts (`expectedVersion`), and edits made while
///   a sync/reset request is in flight.
/// - Never silently falls back to mock data when the server fails.
class ServerpodPreferencesService implements PreferencesService {
  ServerpodPreferencesService({
    required UserPreferencesGateway gateway,
    required LocalKeyValueStore store,
    required String? Function() authUserIdProvider,
    Listenable? authChanges,
  }) : _authUserIdProvider = authUserIdProvider,
       // ignore: prefer_initializing_formals
       _gateway = gateway,
       // ignore: prefer_initializing_formals
       _store = store,
       // ignore: prefer_initializing_formals
       _authChanges = authChanges,
       _activeUserId = _normalizeUserId(authUserIdProvider()),
       _notifier = ValueNotifier<PreferencesState>(
         const PreferencesState(current: UserPreferencesDraft()),
       ) {
    _authChanges?.addListener(_onAuthChanged);
  }

  /// Convenience factory wiring the generated Serverpod [sp.Client] and its
  /// built-in [FlutterAuthSessionManager].
  factory ServerpodPreferencesService.fromClient({
    required sp.Client client,
    LocalKeyValueStore? store,
  }) {
    final auth = client.auth;
    return ServerpodPreferencesService(
      gateway: ClientUserPreferencesGateway(client),
      store: store ?? SharedPreferencesKeyValueStore(),
      authUserIdProvider: () => auth.authInfo?.authUserId.uuid,
      authChanges: auth.authInfoListenable,
    );
  }

  static const String guestCacheKey = 'samanvaya.prefs.guest.v1';

  static String cacheKeyForUser(String? authUserId) {
    final normalized = _normalizeUserId(authUserId);
    if (normalized == null) {
      return guestCacheKey;
    }
    return 'samanvaya.prefs.user.$normalized.v1';
  }

  static UserPreferencesDraft draftFromModel(sp.UserPreferences model) {
    return UserPreferencesDraft(
      preferredLanguage: model.preferredLanguage,
      voiceLocale: model.voiceLocale,
      textScale: model.textScale,
      highContrast: model.highContrast,
      reduceMotion: model.reduceMotion,
      sensoryFriendlyMode: model.sensoryFriendlyMode,
      simplifiedLayout: model.simplifiedLayout,
      captionsEnabled: model.captionsEnabled,
      audioAlertsEnabled: model.audioAlertsEnabled,
      hapticAlertsEnabled: model.hapticAlertsEnabled,
      visualAlertsEnabled: model.visualAlertsEnabled,
    );
  }

  static UserPreferencesSnapshot snapshotFromModel(sp.UserPreferences model) {
    return UserPreferencesSnapshot(
      values: draftFromModel(model),
      version: model.version,
      createdAt: model.createdAt.toUtc(),
      updatedAt: model.updatedAt.toUtc(),
    );
  }

  static sp.UserPreferencesInput inputFromDraft(UserPreferencesDraft draft) {
    final normalized = PreferencesValidation.validateAndNormalize(draft);
    return sp.UserPreferencesInput(
      preferredLanguage: normalized.preferredLanguage,
      voiceLocale: normalized.voiceLocale,
      textScale: normalized.textScale,
      highContrast: normalized.highContrast,
      reduceMotion: normalized.reduceMotion,
      sensoryFriendlyMode: normalized.sensoryFriendlyMode,
      simplifiedLayout: normalized.simplifiedLayout,
      captionsEnabled: normalized.captionsEnabled,
      audioAlertsEnabled: normalized.audioAlertsEnabled,
      hapticAlertsEnabled: normalized.hapticAlertsEnabled,
      visualAlertsEnabled: normalized.visualAlertsEnabled,
    );
  }

  final UserPreferencesGateway _gateway;
  final LocalKeyValueStore _store;
  final String? Function() _authUserIdProvider;
  final Listenable? _authChanges;
  final ValueNotifier<PreferencesState> _notifier;

  String? _activeUserId;
  int _sessionEpoch = 0;
  int _editRevision = 0;
  bool _disposed = false;

  @override
  ValueListenable<PreferencesState> get state => _notifier;

  @override
  Future<void> load() async {
    if (_disposed) return;
    _syncActiveUserIfNeeded();
    final epoch = _sessionEpoch;
    final userId = _activeUserId;
    final startRevision = _editRevision;

    await _readCacheIntoState(
      userId: userId,
      epoch: epoch,
      expectedRevision: startRevision,
    );
    if (_disposed || epoch != _sessionEpoch) return;

    if (userId != null) {
      await syncWithServer();
    }
  }

  @override
  Future<void> update(UserPreferencesDraft draft) async {
    if (_disposed) return;
    _syncActiveUserIfNeeded();
    final epoch = _sessionEpoch;
    final userId = _activeUserId;
    final normalized = PreferencesValidation.validateAndNormalize(draft);
    _editRevision++;
    final current = _notifier.value;
    final nextState = current.copyWith(
      current: normalized,
      isDirty: true,
      clearError: true,
    );
    _notifier.value = nextState;
    if (_disposed || epoch != _sessionEpoch) return;
    await _writeCache(userId: userId, state: nextState);
  }

  @override
  Future<void> syncWithServer() async {
    if (_disposed) return;
    _syncActiveUserIfNeeded();
    final userId = _activeUserId;
    final epoch = _sessionEpoch;

    if (userId == null) {
      final current = _notifier.value;
      if (current.isSyncing || current.errorMessage != null) {
        _notifier.value = current.copyWith(isSyncing: false, clearError: true);
      }
      return;
    }

    final initial = _notifier.value;
    final startRevision = _editRevision;
    _notifier.value = initial.copyWith(isSyncing: true, clearError: true);

    try {
      if (!initial.isDirty) {
        final serverRow = await _gateway.getMyPreferences();
        if (_disposed || epoch != _sessionEpoch) return;
        final snapshot = snapshotFromModel(serverRow);
        if (_editRevision != startRevision) {
          // A newer local edit occurred while fetching; preserve it and keep
          // baseServerVersion unchanged so conflict detection stays accurate.
          final preserved = _notifier.value.copyWith(
            isDirty: true,
            isSyncing: false,
          );
          _notifier.value = preserved;
          await _writeCache(userId: userId, state: preserved);
          return;
        }
        final syncedState = PreferencesState(
          current: snapshot.values,
          baseServerVersion: snapshot.version,
          isDirty: false,
          isSyncing: false,
        );
        _notifier.value = syncedState;
        await _writeCache(userId: userId, state: syncedState);
        return;
      }

      final input = inputFromDraft(initial.current);
      final result = await _gateway.saveMyPreferences(
        input,
        initial.baseServerVersion,
      );
      if (_disposed || epoch != _sessionEpoch) return;

      final serverSnapshot = snapshotFromModel(result.preferences);
      if (result.conflict) {
        final conflictState = _notifier.value.copyWith(
          isSyncing: false,
          isDirty: true,
          conflictServerCopy: serverSnapshot,
          errorMessage:
              'Preference conflict detected (local base '
              'v${initial.baseServerVersion}, server '
              'v${serverSnapshot.version}).',
        );
        _notifier.value = conflictState;
        await _writeCache(userId: userId, state: conflictState);
        return;
      }

      if (_editRevision != startRevision) {
        // The earlier draft succeeded at serverSnapshot.version, but newer
        // local edits arrived in the meantime. Keep them dirty and rebase onto
        // the confirmed server version.
        final preserved = _notifier.value.copyWith(
          baseServerVersion: serverSnapshot.version,
          isDirty: true,
          isSyncing: false,
          clearConflict: true,
          clearError: true,
        );
        _notifier.value = preserved;
        await _writeCache(userId: userId, state: preserved);
        return;
      }

      final syncedState = PreferencesState(
        current: serverSnapshot.values,
        baseServerVersion: serverSnapshot.version,
        isDirty: false,
        isSyncing: false,
      );
      _notifier.value = syncedState;
      await _writeCache(userId: userId, state: syncedState);
    } on sp.UserPreferencesValidationException catch (error) {
      if (_disposed || epoch != _sessionEpoch) return;
      final failed = _notifier.value.copyWith(
        isSyncing: false,
        isDirty: true,
        errorMessage: error.message,
      );
      _notifier.value = failed;
      await _writeCache(userId: userId, state: failed);
      throw PreferencesValidationException(
        field: error.field,
        message: error.message,
      );
    } on PreferencesValidationException catch (error) {
      if (_disposed || epoch != _sessionEpoch) return;
      final failed = _notifier.value.copyWith(
        isSyncing: false,
        isDirty: true,
        errorMessage: error.message,
      );
      _notifier.value = failed;
      await _writeCache(userId: userId, state: failed);
      rethrow;
    } catch (error) {
      if (_disposed || epoch != _sessionEpoch) return;
      final offlineState = _notifier.value.copyWith(
        isSyncing: false,
        errorMessage:
            'Sync failed: changes are preserved locally and can be retried.',
      );
      _notifier.value = offlineState;
      await _writeCache(userId: userId, state: offlineState);
    }
  }

  @override
  Future<void> resolveConflict({required bool keepLocal}) async {
    if (_disposed) return;
    _syncActiveUserIfNeeded();
    final userId = _activeUserId;
    final epoch = _sessionEpoch;
    final current = _notifier.value;

    if (userId == null) {
      final cleared = current.copyWith(clearConflict: true, clearError: true);
      _notifier.value = cleared;
      await _writeCache(userId: null, state: cleared);
      return;
    }

    if (!keepLocal) {
      final serverCopy = current.conflictServerCopy;
      if (serverCopy != null) {
        _editRevision++;
        final adopted = PreferencesState(
          current: serverCopy.values,
          baseServerVersion: serverCopy.version,
          isDirty: false,
          isSyncing: false,
        );
        _notifier.value = adopted;
        await _writeCache(userId: userId, state: adopted);
        return;
      }

      final startRevision = _editRevision;
      _notifier.value = current.copyWith(isSyncing: true, clearError: true);
      try {
        final serverRow = await _gateway.getMyPreferences();
        if (_disposed || epoch != _sessionEpoch) return;
        if (_editRevision != startRevision) {
          final preserved = _notifier.value.copyWith(
            isDirty: true,
            isSyncing: false,
          );
          _notifier.value = preserved;
          await _writeCache(userId: userId, state: preserved);
          return;
        }
        final snapshot = snapshotFromModel(serverRow);
        _editRevision++;
        final adopted = PreferencesState(
          current: snapshot.values,
          baseServerVersion: snapshot.version,
          isDirty: false,
          isSyncing: false,
        );
        _notifier.value = adopted;
        await _writeCache(userId: userId, state: adopted);
      } catch (_) {
        if (_disposed || epoch != _sessionEpoch) return;
        final failed = _notifier.value.copyWith(
          isSyncing: false,
          errorMessage:
              'Unable to load the latest server preferences. Local changes '
              'remain preserved.',
        );
        _notifier.value = failed;
        await _writeCache(userId: userId, state: failed);
      }
      return;
    }

    final expectedVersion =
        current.conflictServerCopy?.version ?? current.baseServerVersion;
    final startRevision = _editRevision;
    _notifier.value = current.copyWith(isSyncing: true, clearError: true);

    try {
      final input = inputFromDraft(current.current);
      final result = await _gateway.saveMyPreferences(input, expectedVersion);
      if (_disposed || epoch != _sessionEpoch) return;

      final serverSnapshot = snapshotFromModel(result.preferences);
      if (result.conflict) {
        final conflictState = _notifier.value.copyWith(
          isSyncing: false,
          isDirty: true,
          conflictServerCopy: serverSnapshot,
          errorMessage:
              'Server preferences changed again (server '
              'v${serverSnapshot.version}). Please review and resolve again.',
        );
        _notifier.value = conflictState;
        await _writeCache(userId: userId, state: conflictState);
        return;
      }

      if (_editRevision != startRevision) {
        final preserved = _notifier.value.copyWith(
          baseServerVersion: serverSnapshot.version,
          isDirty: true,
          isSyncing: false,
          clearConflict: true,
          clearError: true,
        );
        _notifier.value = preserved;
        await _writeCache(userId: userId, state: preserved);
        return;
      }

      final syncedState = PreferencesState(
        current: serverSnapshot.values,
        baseServerVersion: serverSnapshot.version,
        isDirty: false,
        isSyncing: false,
      );
      _notifier.value = syncedState;
      await _writeCache(userId: userId, state: syncedState);
    } on sp.UserPreferencesValidationException catch (error) {
      if (_disposed || epoch != _sessionEpoch) return;
      final failed = _notifier.value.copyWith(
        isSyncing: false,
        isDirty: true,
        errorMessage: error.message,
      );
      _notifier.value = failed;
      await _writeCache(userId: userId, state: failed);
      throw PreferencesValidationException(
        field: error.field,
        message: error.message,
      );
    } catch (_) {
      if (_disposed || epoch != _sessionEpoch) return;
      final failed = _notifier.value.copyWith(
        isSyncing: false,
        isDirty: true,
        errorMessage:
            'Could not save local changes to the server. Changes remain '
            'preserved locally.',
      );
      _notifier.value = failed;
      await _writeCache(userId: userId, state: failed);
    }
  }

  @override
  Future<void> resetToDefaults() async {
    if (_disposed) return;
    _syncActiveUserIfNeeded();
    final userId = _activeUserId;
    final epoch = _sessionEpoch;
    final previousBaseVersion = _notifier.value.baseServerVersion;
    final startRevision = ++_editRevision;

    final localReset = _notifier.value.copyWith(
      current: const UserPreferencesDraft(),
      isDirty: true,
      isSyncing: userId != null,
      clearError: true,
    );
    _notifier.value = localReset;
    await _writeCache(userId: userId, state: localReset);
    if (_disposed || epoch != _sessionEpoch) return;

    if (userId == null) {
      return;
    }

    try {
      final result = await _gateway.resetMyPreferences(previousBaseVersion);
      if (_disposed || epoch != _sessionEpoch) return;

      final serverSnapshot = snapshotFromModel(result.preferences);
      if (result.conflict) {
        final conflictState = _notifier.value.copyWith(
          isSyncing: false,
          isDirty: true,
          conflictServerCopy: serverSnapshot,
          errorMessage:
              'Reset conflict detected (local base v$previousBaseVersion, '
              'server v${serverSnapshot.version}).',
        );
        _notifier.value = conflictState;
        await _writeCache(userId: userId, state: conflictState);
        return;
      }

      if (_editRevision != startRevision) {
        final preserved = _notifier.value.copyWith(
          baseServerVersion: serverSnapshot.version,
          isDirty: true,
          isSyncing: false,
          clearConflict: true,
          clearError: true,
        );
        _notifier.value = preserved;
        await _writeCache(userId: userId, state: preserved);
        return;
      }

      final syncedState = PreferencesState(
        current: serverSnapshot.values,
        baseServerVersion: serverSnapshot.version,
        isDirty: false,
        isSyncing: false,
      );
      _notifier.value = syncedState;
      await _writeCache(userId: userId, state: syncedState);
    } catch (_) {
      if (_disposed || epoch != _sessionEpoch) return;
      final failed = _notifier.value.copyWith(
        isSyncing: false,
        isDirty: true,
        errorMessage:
            'Defaults applied locally; server reset failed and will retry on '
            'sync.',
      );
      _notifier.value = failed;
      await _writeCache(userId: userId, state: failed);
    }
  }

  @override
  bool wouldDisableAllAlerts(UserPreferencesDraft draft) =>
      draft.allAlertsDisabled;

  void _onAuthChanged() {
    if (_disposed) return;
    final previousUserId = _activeUserId;
    final nextUserId = _normalizeUserId(_authUserIdProvider());
    if (previousUserId == nextUserId) {
      return;
    }

    _sessionEpoch++;
    _editRevision = 0;
    final epoch = _sessionEpoch;
    _activeUserId = nextUserId;

    // Immediately clear prior user state so no cross-user data leaks while
    // the new user's isolated cache loads. Guest preferences stay strictly
    // separate and are never transferred into authenticated accounts.
    _notifier.value = const PreferencesState(current: UserPreferencesDraft());

    unawaited(_transitionToUser(nextUserId: nextUserId, epoch: epoch));
  }

  void _syncActiveUserIfNeeded() {
    final nextUserId = _normalizeUserId(_authUserIdProvider());
    if (nextUserId != _activeUserId) {
      _sessionEpoch++;
      _editRevision = 0;
      _activeUserId = nextUserId;
      _notifier.value = const PreferencesState(current: UserPreferencesDraft());
    }
  }

  Future<void> _transitionToUser({
    required String? nextUserId,
    required int epoch,
  }) async {
    final startRevision = _editRevision;
    await _readCacheIntoState(
      userId: nextUserId,
      epoch: epoch,
      expectedRevision: startRevision,
    );
    if (_disposed || epoch != _sessionEpoch) return;

    if (nextUserId == null) {
      return;
    }

    await syncWithServer();
  }

  Future<void> _readCacheIntoState({
    required String? userId,
    required int epoch,
    required int expectedRevision,
  }) async {
    final raw = await _store.readString(cacheKeyForUser(userId));
    if (_disposed || epoch != _sessionEpoch) return;
    if (_editRevision != expectedRevision) return;

    if (raw == null || raw.isEmpty) {
      _notifier.value = const PreferencesState(current: UserPreferencesDraft());
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Cached preferences must be a JSON map.');
      }
      final parsed = _decodeState(decoded);
      _notifier.value = parsed;
    } catch (_) {
      _notifier.value = const PreferencesState(
        current: UserPreferencesDraft(),
        errorMessage: 'Cached preferences could not be read; using defaults.',
      );
    }
  }

  Future<void> _writeCache({
    required String? userId,
    required PreferencesState state,
  }) async {
    final payload = _encodeState(state);
    await _store.writeString(cacheKeyForUser(userId), jsonEncode(payload));
  }

  static Map<String, dynamic> _encodeState(PreferencesState state) {
    final draft = state.current;
    return <String, dynamic>{
      'values': _encodeDraft(draft),
      'baseServerVersion': state.baseServerVersion,
      'isDirty': state.isDirty,
      if (state.conflictServerCopy != null)
        'conflictServerCopy': <String, dynamic>{
          'values': _encodeDraft(state.conflictServerCopy!.values),
          'version': state.conflictServerCopy!.version,
          'updatedAt': state.conflictServerCopy!.updatedAt
              .toUtc()
              .toIso8601String(),
          if (state.conflictServerCopy!.createdAt != null)
            'createdAt': state.conflictServerCopy!.createdAt!
                .toUtc()
                .toIso8601String(),
        },
    };
  }

  static Map<String, dynamic> _encodeDraft(UserPreferencesDraft draft) {
    return <String, dynamic>{
      'preferredLanguage': draft.preferredLanguage,
      'voiceLocale': draft.voiceLocale,
      'textScale': draft.textScale,
      'highContrast': draft.highContrast,
      'reduceMotion': draft.reduceMotion,
      'sensoryFriendlyMode': draft.sensoryFriendlyMode,
      'simplifiedLayout': draft.simplifiedLayout,
      'captionsEnabled': draft.captionsEnabled,
      'audioAlertsEnabled': draft.audioAlertsEnabled,
      'hapticAlertsEnabled': draft.hapticAlertsEnabled,
      'visualAlertsEnabled': draft.visualAlertsEnabled,
    };
  }

  static PreferencesState _decodeState(Map<String, dynamic> json) {
    final rawValues = json['values'];
    if (rawValues is! Map<String, dynamic>) {
      throw const FormatException('Missing values object in cached prefs.');
    }
    final current = PreferencesValidation.validateAndNormalize(
      _decodeDraft(rawValues),
    );
    final baseServerVersion = json['baseServerVersion'];
    final isDirty = json['isDirty'] == true;

    UserPreferencesSnapshot? conflictCopy;
    final rawConflict = json['conflictServerCopy'];
    if (rawConflict is Map<String, dynamic>) {
      final conflictValues = rawConflict['values'];
      final conflictVersion = rawConflict['version'];
      final conflictUpdatedAt = rawConflict['updatedAt'];
      if (conflictValues is Map<String, dynamic> &&
          conflictVersion is int &&
          conflictUpdatedAt is String) {
        final rawCreatedAt = rawConflict['createdAt'];
        conflictCopy = UserPreferencesSnapshot(
          values: PreferencesValidation.validateAndNormalize(
            _decodeDraft(conflictValues),
          ),
          version: conflictVersion,
          updatedAt: DateTime.parse(conflictUpdatedAt).toUtc(),
          createdAt: rawCreatedAt is String
              ? DateTime.parse(rawCreatedAt).toUtc()
              : null,
        );
      }
    }

    return PreferencesState(
      current: current,
      baseServerVersion: baseServerVersion is int ? baseServerVersion : null,
      isDirty: isDirty,
      isSyncing: false,
      conflictServerCopy: conflictCopy,
    );
  }

  static UserPreferencesDraft _decodeDraft(Map<String, dynamic> json) {
    return UserPreferencesDraft(
      preferredLanguage: (json['preferredLanguage'] as String?) ?? 'en',
      voiceLocale: json['voiceLocale'] as String?,
      textScale: (json['textScale'] as num?)?.toDouble() ?? 1.0,
      highContrast: (json['highContrast'] as bool?) ?? false,
      reduceMotion: (json['reduceMotion'] as bool?) ?? false,
      sensoryFriendlyMode: (json['sensoryFriendlyMode'] as bool?) ?? false,
      simplifiedLayout: (json['simplifiedLayout'] as bool?) ?? false,
      captionsEnabled: (json['captionsEnabled'] as bool?) ?? true,
      audioAlertsEnabled: (json['audioAlertsEnabled'] as bool?) ?? true,
      hapticAlertsEnabled: (json['hapticAlertsEnabled'] as bool?) ?? true,
      visualAlertsEnabled: (json['visualAlertsEnabled'] as bool?) ?? true,
    );
  }

  static String? _normalizeUserId(String? userId) {
    final trimmed = userId?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _authChanges?.removeListener(_onAuthChanged);
    _notifier.dispose();
  }
}
