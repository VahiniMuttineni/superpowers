import 'package:flutter_test/flutter_test.dart';
import 'package:samanvaya/core/services/accessibility_profile_service.dart';
import 'package:samanvaya/core/services/mock_accessibility_profile_service.dart';

void main() {
  group('MockAccessibilityProfileService', () {
    test('defaults to guest profile and non-editable state', () async {
      final service = MockAccessibilityProfileService();
      final profile = await service.getProfile();

      expect(profile, UserDisplayProfile.guest);
      expect(profile.isGuest, isTrue);
      expect(await service.canEditProfile(), isFalse);
    });

    test('supports switching to a signed-in mock profile', () async {
      final service = MockAccessibilityProfileService();
      const memberProfile = UserDisplayProfile(
        displayName: 'Asha',
        email: 'asha@example.com',
        isGuest: false,
      );

      service.setMockProfile(memberProfile, editable: true);
      expect(await service.getProfile(), memberProfile);
      expect(await service.canEditProfile(), isTrue);
    });
  });
}
