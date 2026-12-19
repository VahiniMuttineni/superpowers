/// Result of checking a user's or global provider quota.
class RoutingRateLimitDecision {
  const RoutingRateLimitDecision.allowed()
    : allowed = true,
      retryAfterSeconds = 0;

  const RoutingRateLimitDecision.denied({required this.retryAfterSeconds})
    : allowed = false;

  final bool allowed;
  final int retryAfterSeconds;
}

/// Bounded in-memory per-user AND global sliding-window quota limiter.
///
/// Only opaque user keys and request timestamps are held in memory; no GPS
/// coordinates, destinations, or search queries are ever stored.
///
/// **Deployment limitation:** This limiter is **per-process / in-memory**.
/// It protects a single-instance deployment (such as Serverpod Cloud Starter's
/// single podlet), but does **NOT** coordinate quotas across horizontally
/// scaled instances or preserve counts across process restarts. Distributed
/// multi-instance deployments require a shared backing store (e.g. Redis).
class PerUserRoutingRateLimiter {
  PerUserRoutingRateLimiter({
    this.maxPerMinute = defaultMaxPerMinute,
    this.maxPerHour = defaultMaxPerHour,
    this.globalMaxPerMinute = defaultGlobalMaxPerMinute,
    this.globalMaxPerDay = defaultGlobalMaxPerDay,
    this.maxTrackedUsers = defaultMaxTrackedUsers,
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  // Conservative buffers below OpenRouteService Standard free tier:
  // Directions: 40 req/min, 2,000 req/day.
  static const int defaultMaxPerMinute = 10;
  static const int defaultMaxPerHour = 100;
  static const int defaultGlobalMaxPerMinute = 35;
  static const int defaultGlobalMaxPerDay = 1800;
  static const int defaultMaxTrackedUsers = 5000;

  static const Duration _minuteWindow = Duration(minutes: 1);
  static const Duration _hourWindow = Duration(hours: 1);
  static const Duration _dayWindow = Duration(hours: 24);

  final int maxPerMinute;
  final int maxPerHour;
  final int globalMaxPerMinute;
  final int globalMaxPerDay;
  final int maxTrackedUsers;
  final DateTime Function() _clock;

  final Map<String, List<DateTime>> _requestsByUser = {};
  final List<DateTime> _globalHistory = [];

  /// Checks both global and per-user quotas before recording a request.
  RoutingRateLimitDecision acquire(String userKey) {
    final now = _clock().toUtc();
    _pruneIfNeeded(now);

    // 1. Check global rolling 24h cap first.
    _globalHistory.removeWhere((t) => now.difference(t) >= _dayWindow);
    if (_globalHistory.length >= globalMaxPerDay) {
      final oldest = _globalHistory.first;
      final waitSeconds = (_dayWindow - now.difference(oldest)).inSeconds.clamp(
        1,
        86400,
      );
      return RoutingRateLimitDecision.denied(retryAfterSeconds: waitSeconds);
    }

    // 2. Check global rolling 1m cap.
    final globalMinute = _globalHistory
        .where((t) => now.difference(t) < _minuteWindow)
        .toList(growable: false);
    if (globalMinute.length >= globalMaxPerMinute) {
      final oldest = globalMinute.first;
      final waitSeconds = (_minuteWindow - now.difference(oldest)).inSeconds
          .clamp(1, 60);
      return RoutingRateLimitDecision.denied(retryAfterSeconds: waitSeconds);
    }

    // 3. Check per-user rolling 1h and 1m caps.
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

    // Commit both global and per-user timestamps together.
    _globalHistory.add(now);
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
