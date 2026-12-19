import 'package:flutter/foundation.dart';

import 'sign_token.dart';

/// Playback lifecycle status reported by [SignAvatarService.playbackState].
enum SignAvatarPlaybackStatus {
  idle,
  loading,
  playing,
  paused,
  completed,
  unsupportedFallback,
  error,
}

/// Immutable state snapshot for 3D sign avatar playback.
@immutable
class SignAvatarPlaybackState {
  const SignAvatarPlaybackState({
    required this.status,
    this.activeToken,
    this.progress = 0.0,
    this.activeIndex = 0,
    this.totalTokens = 0,
    this.errorMessage,
    this.isUnavailable = false,
  });

  const SignAvatarPlaybackState.idle()
    : status = SignAvatarPlaybackStatus.idle,
      activeToken = null,
      progress = 0.0,
      activeIndex = 0,
      totalTokens = 0,
      errorMessage = null,
      isUnavailable = false;

  final SignAvatarPlaybackStatus status;
  final SignToken? activeToken;
  final double progress;
  final int activeIndex;
  final int totalTokens;
  final String? errorMessage;
  final bool isUnavailable;

  SignAvatarPlaybackState copyWith({
    SignAvatarPlaybackStatus? status,
    SignToken? activeToken,
    bool clearActiveToken = false,
    double? progress,
    int? activeIndex,
    int? totalTokens,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool? isUnavailable,
  }) {
    return SignAvatarPlaybackState(
      status: status ?? this.status,
      activeToken: clearActiveToken ? null : (activeToken ?? this.activeToken),
      progress: (progress ?? this.progress).clamp(0.0, 1.0),
      activeIndex: activeIndex ?? this.activeIndex,
      totalTokens: totalTokens ?? this.totalTokens,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
      isUnavailable: isUnavailable ?? this.isUnavailable,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SignAvatarPlaybackState &&
            runtimeType == other.runtimeType &&
            status == other.status &&
            activeToken == other.activeToken &&
            progress == other.progress &&
            activeIndex == other.activeIndex &&
            totalTokens == other.totalTokens &&
            errorMessage == other.errorMessage &&
            isUnavailable == other.isUnavailable;
  }

  @override
  int get hashCode => Object.hash(
    status,
    activeToken,
    progress,
    activeIndex,
    totalTokens,
    errorMessage,
    isUnavailable,
  );

  @override
  String toString() =>
      'SignAvatarPlaybackState(status: $status, activeToken: $activeToken, '
      'progress: $progress, activeIndex: $activeIndex, '
      'totalTokens: $totalTokens, errorMessage: $errorMessage)';
}
