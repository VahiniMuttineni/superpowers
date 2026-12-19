import 'package:flutter/foundation.dart';

import '../models/accessibility_feature_state.dart';
import '../models/schedule_entry.dart';
import '../services/visual_schedule_service.dart';

/// State controller for local-first visual schedules.
///
/// Keeps CRUD, validation, retry, and error handling logic out of UI widgets,
/// and protects against stale async updates and post-dispose notifications.
class VisualScheduleController extends ChangeNotifier {
  VisualScheduleController({required this._service}) {
    _service.entries.addListener(_onServiceEntriesChanged);
  }

  final VisualScheduleService _service;

  AccessibilityFeatureState<List<ScheduleEntry>> _state =
      const AccessibilityFeatureState<List<ScheduleEntry>>.loading();
  bool _disposed = false;
  int _activeLoadToken = 0;

  /// Current immutable schedule feature state.
  AccessibilityFeatureState<List<ScheduleEntry>> get state => _state;

  /// Current list of loaded entries (empty list when not yet loaded).
  List<ScheduleEntry> get entries => _state.data ?? const <ScheduleEntry>[];

  /// Loads schedule entries from the underlying [VisualScheduleService].
  Future<void> load() async {
    final token = ++_activeLoadToken;
    _emit(
      AccessibilityFeatureState<List<ScheduleEntry>>.loading(data: _state.data),
    );

    try {
      await _service.load();
      if (_disposed || token != _activeLoadToken) {
        return;
      }
      _emit(
        AccessibilityFeatureState<List<ScheduleEntry>>.success(
          List<ScheduleEntry>.unmodifiable(_service.entries.value),
        ),
      );
    } on VisualScheduleUnavailableException catch (e) {
      if (_disposed || token != _activeLoadToken) {
        return;
      }
      _emit(
        AccessibilityFeatureState<List<ScheduleEntry>>.unavailable(
          e.message,
          data: _state.data,
        ),
      );
    } on VisualScheduleException catch (e) {
      if (_disposed || token != _activeLoadToken) {
        return;
      }
      _emit(
        AccessibilityFeatureState<List<ScheduleEntry>>.error(
          e.message,
          data: _state.data,
        ),
      );
    } catch (_) {
      if (_disposed || token != _activeLoadToken) {
        return;
      }
      _emit(
        AccessibilityFeatureState<List<ScheduleEntry>>.error(
          'Something went wrong while loading your schedule. Please retry.',
          data: _state.data,
        ),
      );
    }
  }

  /// Retries loading schedule entries after an error or unavailable state.
  Future<void> retry() => load();

  /// Validates and adds a new [ScheduleEntry].
  ///
  /// Returns `true` when saved successfully, or `false` when validation or
  /// persistence fails.
  Future<bool> addEntry(ScheduleEntry entry) {
    final normalized = entry.normalized();
    final validationError = normalized.validate();
    if (validationError != null) {
      _emitError(validationError);
      return Future<bool>.value(false);
    }
    return _runMutation(() => _service.save(normalized));
  }

  /// Validates and updates an existing [ScheduleEntry].
  ///
  /// Returns `true` when updated successfully, or `false` when the entry is
  /// invalid, missing, or fails to persist.
  Future<bool> updateEntry(ScheduleEntry entry) {
    final normalized = entry.normalized();
    final validationError = normalized.validate();
    if (validationError != null) {
      _emitError(validationError);
      return Future<bool>.value(false);
    }
    final exists = _service.entries.value.any(
      (item) => item.id == normalized.id,
    );
    if (!exists) {
      _emitError('Schedule entry "${normalized.id}" was not found.');
      return Future<bool>.value(false);
    }
    return _runMutation(() => _service.save(normalized));
  }

  /// Toggles completion status for the entry matching [id].
  Future<bool> toggleCompleted(String id) {
    if (id.trim().isEmpty) {
      _emitError('Schedule entry ID cannot be empty.');
      return Future<bool>.value(false);
    }
    return _runMutation(() => _service.toggleCompleted(id));
  }

  /// Deletes the entry matching [id].
  Future<bool> deleteEntry(String id) {
    if (id.trim().isEmpty) {
      _emitError('Schedule entry ID cannot be empty.');
      return Future<bool>.value(false);
    }
    return _runMutation(() => _service.remove(id));
  }

  Future<bool> _runMutation(Future<void> Function() action) async {
    if (_disposed) {
      return false;
    }

    _emit(
      _state.copyWith(
        isSubmitting: true,
        clearErrorMessage: true,
        clearUnavailableMessage: true,
      ),
    );

    try {
      await action();
      if (_disposed) {
        return false;
      }
      _emit(
        AccessibilityFeatureState<List<ScheduleEntry>>.success(
          List<ScheduleEntry>.unmodifiable(_service.entries.value),
        ),
      );
      return true;
    } on VisualScheduleUnavailableException catch (e) {
      if (_disposed) {
        return false;
      }
      _emit(
        AccessibilityFeatureState<List<ScheduleEntry>>.unavailable(
          e.message,
          data: _state.data,
        ),
      );
      return false;
    } on VisualScheduleException catch (e) {
      if (_disposed) {
        return false;
      }
      _emitError(e.message);
      return false;
    } catch (_) {
      if (_disposed) {
        return false;
      }
      _emitError(
        'Something went wrong while updating your schedule. Please retry.',
      );
      return false;
    }
  }

  void _onServiceEntriesChanged() {
    if (_disposed || _state.isLoading) {
      return;
    }
    if (_state.isSuccess) {
      _emit(
        AccessibilityFeatureState<List<ScheduleEntry>>.success(
          List<ScheduleEntry>.unmodifiable(_service.entries.value),
        ),
      );
    }
  }

  void _emitError(String message) {
    _emit(
      AccessibilityFeatureState<List<ScheduleEntry>>.error(
        message,
        data: _state.data,
      ),
    );
  }

  void _emit(AccessibilityFeatureState<List<ScheduleEntry>> next) {
    _state = next;
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _activeLoadToken++;
    _service.entries.removeListener(_onServiceEntriesChanged);
    super.dispose();
  }
}
