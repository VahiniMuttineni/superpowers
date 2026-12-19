import 'package:flutter/foundation.dart';

import 'preferences_service.dart';

/// In-memory [PreferencesService] implementation for guest mode, offline UI
/// development, and unit/widget testing without a Serverpod backend.
///
/// Includes a simulated server row so callers and tests can exercise
/// optimistic-concurrency conflicts and preserve unsynced local edits.
class MockPreferencesService implements PreferencesService {
  MockPreferencesService({
    UserPreferencesDraft initialDraft = const UserPreferencesDraft(),
    UserPreferencesSnapshot? initialServerCopy,
    bool simulateOffline = false,
  }) : _serverCopy = initialServerCopy,
       // ignore: prefer_initializing_formals
       _simulateOffline = simulateOffline,
       _notifier = ValueNotifier<PreferencesState>(
         PreferencesState(
           current: PreferencesValidation.validateAndNormalize(initialDraft),
           baseServerVersion: initialServerCopy?.version,
           isDirty: false,
         ),
       );

  final ValueNotifier<PreferencesState> _notifier;
  UserPreferencesSnapshot? _serverCopy;
  bool _simulateOffline;

  /// Current simulated server copy (read-only helper for tests and demos).
  UserPreferencesSnapshot? get serverCopy => _serverCopy;

  /// Toggles offline simulation for testing deferred sync behavior.
  set simulateOffline(bool value) => _simulateOffline = value;

  @override
  ValueListenable<PreferencesState> get state => _notifier;

  @override
  Future<void> load() async {
    if (_simulateOffline || _serverCopy == null) {
      return;
    }

    final currentState = _notifier.value;
    if (!currentState.isDirty) {
      _notifier.value = currentState.copyWith(
        current: _serverCopy!.values,
        baseServerVersion: _serverCopy!.version,
        clearConflict: true,
        clearError: true,
      );
    }
  }

  @override
  Future<void> update(UserPreferencesDraft draft) async {
    final normalized = PreferencesValidation.validateAndNormalize(draft);
    _notifier.value = _notifier.value.copyWith(
      current: normalized,
      isDirty: true,
      clearError: true,
    );
  }

  @override
  Future<void> syncWithServer() async {
    if (_simulateOffline) {
      _notifier.value = _notifier.value.copyWith(
        isSyncing: false,
        errorMessage: 'Offline: changes kept locally and will sync later.',
      );
      return;
    }

    final currentState = _notifier.value;
    _notifier.value = currentState.copyWith(isSyncing: true, clearError: true);

    final now = DateTime.now().toUtc();
    final server = _serverCopy;

    if (server == null) {
      // No row on server yet: create version 1.
      final created = UserPreferencesSnapshot(
        values: currentState.current,
        version: 1,
        createdAt: now,
        updatedAt: now,
      );
      _serverCopy = created;
      _notifier.value = currentState.copyWith(
        current: created.values,
        baseServerVersion: created.version,
        isDirty: false,
        isSyncing: false,
        clearConflict: true,
        clearError: true,
      );
      return;
    }

    if (!currentState.isDirty) {
      // Clean local copy: adopt latest server state.
      _notifier.value = currentState.copyWith(
        current: server.values,
        baseServerVersion: server.version,
        isSyncing: false,
        clearConflict: true,
        clearError: true,
      );
      return;
    }

    if (currentState.baseServerVersion != server.version) {
      // Optimistic concurrency mismatch: preserve unsynced local edits.
      _notifier.value = currentState.copyWith(
        isSyncing: false,
        conflictServerCopy: server,
        errorMessage:
            'Preference conflict detected (local base v${currentState.baseServerVersion}, server v${server.version}).',
      );
      return;
    }

    // Matching version: increment server-authoritative version.
    final updated = UserPreferencesSnapshot(
      values: currentState.current,
      version: server.version + 1,
      createdAt: server.createdAt ?? now,
      updatedAt: now,
    );
    _serverCopy = updated;
    _notifier.value = currentState.copyWith(
      current: updated.values,
      baseServerVersion: updated.version,
      isDirty: false,
      isSyncing: false,
      clearConflict: true,
      clearError: true,
    );
  }

  @override
  Future<void> resolveConflict({required bool keepLocal}) async {
    final server = _serverCopy;
    if (server == null) {
      _notifier.value = _notifier.value.copyWith(
        clearConflict: true,
        clearError: true,
      );
      return;
    }

    if (!keepLocal) {
      _notifier.value = _notifier.value.copyWith(
        current: server.values,
        baseServerVersion: server.version,
        isDirty: false,
        isSyncing: false,
        clearConflict: true,
        clearError: true,
      );
      return;
    }

    final now = DateTime.now().toUtc();
    final updated = UserPreferencesSnapshot(
      values: _notifier.value.current,
      version: server.version + 1,
      createdAt: server.createdAt ?? now,
      updatedAt: now,
    );
    _serverCopy = updated;
    _notifier.value = _notifier.value.copyWith(
      current: updated.values,
      baseServerVersion: updated.version,
      isDirty: false,
      isSyncing: false,
      clearConflict: true,
      clearError: true,
    );
  }

  @override
  Future<void> resetToDefaults() async {
    await update(const UserPreferencesDraft());
  }

  @override
  bool wouldDisableAllAlerts(UserPreferencesDraft draft) =>
      draft.allAlertsDisabled;

  /// Simulates another device updating the server row to test conflict handling.
  void simulateRemoteServerUpdate(UserPreferencesDraft remoteDraft) {
    final normalized = PreferencesValidation.validateAndNormalize(remoteDraft);
    final now = DateTime.now().toUtc();
    final nextVersion = (_serverCopy?.version ?? 0) + 1;
    _serverCopy = UserPreferencesSnapshot(
      values: normalized,
      version: nextVersion,
      createdAt: _serverCopy?.createdAt ?? now,
      updatedAt: now,
    );
  }

  @override
  void dispose() {
    _notifier.dispose();
  }
}
