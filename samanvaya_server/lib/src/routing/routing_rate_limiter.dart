/// Result of checking a user's routing rate-limit quota.
class RoutingRateLimitDecision {
  const RoutingRateLimitDecision.allowed()
    : allowed = true,
      retryAfterSeconds = 0;

  const RoutingRateLimitDecision.denied({required this.retryAfterSeconds})
    : allowed = false;

  final bool allowed;
  final int retryAfterSeconds;
}

/// Bounded in-memory per-user sliding-window rate limiter protecting the
/// shared OpenRouteService quota without storing user coordinates.
///
/// Only opaque authenticated user keys and request timestamps are held in
/// memory; expired entries are pruned opportunistically.
class PerUserRoutingRateLimiter {
  PerUserRoutingRateLimiter({
    this.maxPerMinute = defaultMaxPerMinute,
    this.maxPerHour = defaultMaxPerHour,
    this.maxTrackedUsers = defaultMaxTrackedUsers,
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  static const int defaultMaxPerMinute = 10;
  static const int defaultMaxPerHour = 100;
  static const int defaultMaxTrackedUsers = 5000;

  static const Duration _minuteWindow = Duration(minutes: 1);
  static const Duration _hourWindow = Duration(hours: 1);

  final int maxPerMinute;
  final int maxPerHour;
  final int maxTrackedUsers;
  final DateTime Function() _clock;

  final Map<String, List<DateTime>> _requestsByUser = {};

  /// Checks and records a request for [userKey] if within quota.
  RoutingRateLimitDecision acquire(String userKey) {
    final now = _clock().toUtc();
    _pruneIfNeeded(now);

    final history = _requestsByUser[userKey] ?? <DateTime>[];
    history.removeWhere(
      (timestamp) => now.difference(timestamp) >= _hourWindow,
    );

    if (history.length >= maxPerHour) {
      final oldest = history.first;
      final waitSeconds = (_hourWindow - now.difference(oldest)).inSeconds
          .clamp(1, 3600);
      _requestsByUser[userKey] = history;
      return RoutingRateLimitDecision.denied(retryAfterSeconds: waitSeconds);
    }

    final recentMinute = history
        .where((timestamp) => now.difference(timestamp) < _minuteWindow)
        .toList(growable: false);
    if (recentMinute.length >= maxPerMinute) {
      final oldestMinute = recentMinute.first;
      final waitSeconds = (_minuteWindow - now.difference(oldestMinute))
          .inSeconds
          .clamp(1, 60);
      _requestsByUser[userKey] = history;
      return RoutingRateLimitDecision.denied(retryAfterSeconds: waitSeconds);
    }

    history.add(now);
    _requestsByUser[userKey] = history;
    return const RoutingRateLimitDecision.allowed();
  }

  void _pruneIfNeeded(DateTime now) {
    if (_requestsByUser.length < maxTrackedUsers) {
      return;
    }
    final emptyKeys = <String>[];
    _requestsByUser.forEach((key, timestamps) {
      timestamps.removeWhere((t) => now.difference(t) >= _hourWindow);
      if (timestamps.isEmpty) {
        emptyKeys.add(key);
      }
    });
    for (final key in emptyKeys) {
      _requestsByUser.remove(key);
    }
    if (_requestsByUser.length >= maxTrackedUsers) {
      final overflow = _requestsByUser.length - maxTrackedUsers + 1;
      final oldestKeys = _requestsByUser.keys.take(overflow).toList();
      for (final key in oldestKeys) {
        _requestsByUser.remove(key);
      }
    }
  }
}
