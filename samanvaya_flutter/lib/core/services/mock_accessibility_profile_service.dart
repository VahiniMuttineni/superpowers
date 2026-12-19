import 'accessibility_profile_service.dart';

/// In-memory [AccessibilityProfileService] for guest/offline development and
/// testing without a running Serverpod server.
class MockAccessibilityProfileService implements AccessibilityProfileService {
  MockAccessibilityProfileService({
    UserDisplayProfile initialProfile = UserDisplayProfile.guest,
    bool editable = false,
  }) : _profile = initialProfile,
       // ignore: prefer_initializing_formals
       _editable = editable;

  UserDisplayProfile _profile;
  bool _editable;

  /// Updates the simulated profile (useful in tests and mock sign-in toggles).
  void setMockProfile(UserDisplayProfile profile, {bool editable = false}) {
    _profile = profile;
    _editable = editable;
  }

  @override
  Future<UserDisplayProfile> getProfile() async => _profile;

  @override
  Future<bool> canEditProfile() async => !_profile.isGuest && _editable;
}
