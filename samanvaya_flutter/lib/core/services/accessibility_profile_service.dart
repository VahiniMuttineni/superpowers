import 'package:flutter/foundation.dart';

/// Read-only display profile returned by [AccessibilityProfileService].
///
/// Reuses Serverpod's built-in `serverpod_auth_core_profile` data when signed
/// in, or represents a local guest user when signed out or offline.
@immutable
class UserDisplayProfile {
  const UserDisplayProfile({
    required this.displayName,
    this.email,
    required this.isGuest,
    this.avatarUrl,
  });

  /// Default profile shown for unauthenticated or guest users.
  static const UserDisplayProfile guest = UserDisplayProfile(
    displayName: 'Guest',
    isGuest: true,
  );

  final String displayName;
  final String? email;
  final bool isGuest;
  final String? avatarUrl;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UserDisplayProfile &&
            displayName == other.displayName &&
            email == other.email &&
            isGuest == other.isGuest &&
            avatarUrl == other.avatarUrl;
  }

  @override
  int get hashCode => Object.hash(displayName, email, isGuest, avatarUrl);
}

/// Facade over Member 1's Serverpod Auth Core user profile endpoint.
///
/// Avoids creating a duplicate profile table; edit capability remains deferred
/// until `UserProfileEditBaseEndpoint` is enabled.
abstract interface class AccessibilityProfileService {
  /// Returns the signed-in user's display profile, or [UserDisplayProfile.guest]
  /// when unauthenticated or offline without a cached profile.
  Future<UserDisplayProfile> getProfile();

  /// Returns `true` only when profile editing is enabled on the backend and
  /// the current user is authenticated.
  Future<bool> canEditProfile();
}
