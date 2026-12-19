import 'package:flutter/foundation.dart';

import '../../../core/services/accessibility_profile_service.dart';
import '../../../core/services/preferences_service.dart';

/// Controller binding [AccessibilityProfileService] and Member 1's shared
/// [PreferencesService] to `AccessibilityProfileScreen`.
///
/// Holds no separate copy of preference state — reads directly from
/// [_preferencesService.state].
class AccessibilityProfileController extends ChangeNotifier {
  AccessibilityProfileController({
    required this._profileService,
    required this._preferencesService,
  }) {
    _preferencesService.state.addListener(_onPreferencesChanged);
  }

  final AccessibilityProfileService _profileService;
  final PreferencesService _preferencesService;

  UserDisplayProfile _profile = UserDisplayProfile.guest;
  bool _canEditProfile = false;
  bool _isLoadingProfile = false;
  String? _profileError;
  String? _validationError;
  bool _disposed = false;

  UserDisplayProfile get profile => _profile;
  bool get canEditProfile => _canEditProfile;
  bool get isLoadingProfile => _isLoadingProfile;
  String? get profileError => _profileError;
  String? get validationError => _validationError;

  PreferencesState get preferencesState => _preferencesService.state.value;
  UserPreferencesDraft get currentPreferences => preferencesState.current;

  /// Loads display profile (falling back to Guest on error) and refreshes
  /// cached/synced preferences from [PreferencesService].
  Future<void> load() async {
    if (_disposed) {
      return;
    }

    _isLoadingProfile = true;
    _profileError = null;
    _safeNotify();

    try {
      final loadedProfile = await _profileService.getProfile();
      final editable = await _profileService.canEditProfile();
      if (_disposed) {
        return;
      }
      _profile = loadedProfile;
      _canEditProfile = editable;
    } catch (_) {
      if (_disposed) {
        return;
      }
      _profile = UserDisplayProfile.guest;
      _canEditProfile = false;
      _profileError = 'Could not load profile details. Showing Guest mode.';
    } finally {
      if (!_disposed) {
        _isLoadingProfile = false;
      }
    }

    await _preferencesService.load();
    _safeNotify();
  }

  /// Validates and saves [draft] through [PreferencesService].
  ///
  /// Returns `true` when accepted, or `false` if validation fails.
  Future<bool> updatePreferences(UserPreferencesDraft draft) async {
    try {
      _validationError = null;
      await _preferencesService.update(draft);
      _safeNotify();
      return true;
    } on PreferencesValidationException catch (e) {
      _validationError = e.message;
      _safeNotify();
      return false;
    }
  }

  /// Delegates optimistic-concurrency check for disabling all alert channels.
  bool wouldDisableAllAlerts(UserPreferencesDraft draft) =>
      _preferencesService.wouldDisableAllAlerts(draft);

  /// Triggers server sync via [PreferencesService].
  Future<void> syncWithServer() => _preferencesService.syncWithServer();

  /// Resets editable preferences to accessible defaults.
  Future<void> resetToDefaults() async {
    _validationError = null;
    await _preferencesService.resetToDefaults();
    _safeNotify();
  }

  /// Resolves an active preference conflict via [PreferencesService].
  Future<void> resolveConflict({required bool keepLocal}) async {
    await _preferencesService.resolveConflict(keepLocal: keepLocal);
    _safeNotify();
  }

  void clearValidationError() {
    if (_validationError != null) {
      _validationError = null;
      _safeNotify();
    }
  }

  void _onPreferencesChanged() {
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _preferencesService.state.removeListener(_onPreferencesChanged);
    super.dispose();
  }
}
