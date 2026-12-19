import 'package:flutter/foundation.dart';

/// Common four-state lifecycle convention shared across Samanvaya features.
enum AccessibilityFeatureStatus { loading, success, error, unavailable }

/// Generic immutable state container for accessibility feature controllers.
@immutable
class AccessibilityFeatureState<T> {
  const AccessibilityFeatureState({
    required this.status,
    this.data,
    this.errorMessage,
    this.unavailableMessage,
    this.isSubmitting = false,
  });

  /// Initial loading state with optional stale [data].
  const AccessibilityFeatureState.loading({T? data})
    : this(status: AccessibilityFeatureStatus.loading, data: data);

  /// Successful state holding [data].
  const AccessibilityFeatureState.success(T data)
    : this(status: AccessibilityFeatureStatus.success, data: data);

  /// Recoverable error state preserving optional existing [data].
  const AccessibilityFeatureState.error(String message, {T? data})
    : this(
        status: AccessibilityFeatureStatus.error,
        data: data,
        errorMessage: message,
      );

  /// Unavailable feature/service state preserving optional [data].
  const AccessibilityFeatureState.unavailable(String message, {T? data})
    : this(
        status: AccessibilityFeatureStatus.unavailable,
        data: data,
        unavailableMessage: message,
      );

  final AccessibilityFeatureStatus status;
  final T? data;
  final String? errorMessage;
  final String? unavailableMessage;

  /// True while a mutation (add/update/delete/toggle) is in progress.
  final bool isSubmitting;

  bool get isLoading => status == AccessibilityFeatureStatus.loading;
  bool get isSuccess => status == AccessibilityFeatureStatus.success;
  bool get isError => status == AccessibilityFeatureStatus.error;
  bool get isUnavailable => status == AccessibilityFeatureStatus.unavailable;
  bool get hasData => data != null;

  AccessibilityFeatureState<T> copyWith({
    AccessibilityFeatureStatus? status,
    T? data,
    bool clearData = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? unavailableMessage,
    bool clearUnavailableMessage = false,
    bool? isSubmitting,
  }) {
    return AccessibilityFeatureState<T>(
      status: status ?? this.status,
      data: clearData ? null : (data ?? this.data),
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      unavailableMessage: clearUnavailableMessage
          ? null
          : (unavailableMessage ?? this.unavailableMessage),
      isSubmitting: isSubmitting ?? this.isSubmitting,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is AccessibilityFeatureState<T> &&
        other.status == status &&
        other.data == data &&
        other.errorMessage == errorMessage &&
        other.unavailableMessage == unavailableMessage &&
        other.isSubmitting == isSubmitting;
  }

  @override
  int get hashCode =>
      Object.hash(status, data, errorMessage, unavailableMessage, isSubmitting);
}
