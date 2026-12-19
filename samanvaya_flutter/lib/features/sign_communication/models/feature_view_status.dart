import 'package:flutter/foundation.dart';

/// Standard four-state feature availability convention defined in `docs/api_contracts.md`.
enum SignFeatureStatus { loading, success, error, unavailable }

/// Captures status, user-facing guidance, and retry eligibility for a feature mode.
@immutable
class SignFeatureStateInfo {
  const SignFeatureStateInfo({
    required this.status,
    this.message,
    this.canRetry = false,
  });

  const SignFeatureStateInfo.loading([this.message])
    : status = SignFeatureStatus.loading,
      canRetry = false;

  const SignFeatureStateInfo.success([this.message])
    : status = SignFeatureStatus.success,
      canRetry = false;

  const SignFeatureStateInfo.error(String this.message, {this.canRetry = true})
    : status = SignFeatureStatus.error;

  const SignFeatureStateInfo.unavailable(
    String this.message, {
    this.canRetry = false,
  }) : status = SignFeatureStatus.unavailable;

  final SignFeatureStatus status;
  final String? message;
  final bool canRetry;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SignFeatureStateInfo &&
            runtimeType == other.runtimeType &&
            status == other.status &&
            message == other.message &&
            canRetry == other.canRetry;
  }

  @override
  int get hashCode => Object.hash(status, message, canRetry);

  @override
  String toString() =>
      'SignFeatureStateInfo(status: $status, message: $message, '
      'canRetry: $canRetry)';
}
