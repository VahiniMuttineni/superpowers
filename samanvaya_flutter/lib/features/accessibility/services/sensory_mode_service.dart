import 'package:flutter/foundation.dart';

import '../../../core/services/preferences_service.dart';
import '../models/sensory_profile.dart';

/// Local Dart interface for sensory-friendly display preferences matching
/// `docs/api_contracts.md` Section 7.9.
abstract interface class SensoryModeService {
  ValueListenable<SensoryProfile> get activeProfile;
  Future<void> setSensoryFriendlyMode(bool enabled);
  Future<void> setSimplifiedLayout(bool enabled);
  Future<void> setReduceMotion(bool enabled);
  Future<void> setHighContrast(bool enabled);
}

/// Thin facade delegating directly to Member 1's shared [PreferencesService].
///
/// Does **not** maintain a second preferences store or persistence layer.
class PreferencesSensoryModeService implements SensoryModeService {
  PreferencesSensoryModeService({required this._preferencesService})
    : _profileNotifier = ValueNotifier<SensoryProfile>(
        _toProfile(_preferencesService.state.value.current),
      ) {
    _preferencesService.state.addListener(_onPreferencesChanged);
  }

  final PreferencesService _preferencesService;
  final ValueNotifier<SensoryProfile> _profileNotifier;

  static SensoryProfile _toProfile(UserPreferencesDraft draft) {
    return SensoryProfile(
      sensoryFriendlyMode: draft.sensoryFriendlyMode,
      simplifiedLayout: draft.simplifiedLayout,
      reduceMotion: draft.reduceMotion,
      highContrast: draft.highContrast,
      textScale: draft.textScale,
    ).clamped();
  }

  void _onPreferencesChanged() {
    final next = _toProfile(_preferencesService.state.value.current);
    if (_profileNotifier.value != next) {
      _profileNotifier.value = next;
    }
  }

  @override
  ValueListenable<SensoryProfile> get activeProfile => _profileNotifier;

  @override
  Future<void> setSensoryFriendlyMode(bool enabled) {
    final current = _preferencesService.state.value.current;
    return _preferencesService.update(
      current.copyWith(sensoryFriendlyMode: enabled),
    );
  }

  @override
  Future<void> setSimplifiedLayout(bool enabled) {
    final current = _preferencesService.state.value.current;
    return _preferencesService.update(
      current.copyWith(simplifiedLayout: enabled),
    );
  }

  @override
  Future<void> setReduceMotion(bool enabled) {
    final current = _preferencesService.state.value.current;
    return _preferencesService.update(current.copyWith(reduceMotion: enabled));
  }

  @override
  Future<void> setHighContrast(bool enabled) {
    final current = _preferencesService.state.value.current;
    return _preferencesService.update(current.copyWith(highContrast: enabled));
  }

  /// Detaches from [PreferencesService] and disposes the derived notifier.
  void dispose() {
    _preferencesService.state.removeListener(_onPreferencesChanged);
    _profileNotifier.dispose();
  }
}
