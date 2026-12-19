import 'dart:async';

import 'package:samanvaya_client/samanvaya_client.dart' as sp;
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

/// Outcome of attempting to ensure an individual Serverpod session during
/// OTP-free onboarding.
enum AnonymousAuthStatus {
  /// A new per-user anonymous Serverpod session was created and stored.
  authenticated,

  /// An existing valid session (anonymous or email) was already present and
  /// reused without creating a duplicate account.
  reusedExisting,

  /// Running explicitly in mock mode (`USE_MOCK_SERVICES=true`); no server
  /// authentication was requested or simulated.
  skippedMock,

  /// Server rejected anonymous account creation due to per-IP rate limiting.
  rateLimited,

  /// Server policy blocked anonymous account creation.
  blocked,

  /// Backend was unreachable, timed out, or returned an unexpected error.
  networkError,
}

/// Structured result returned by [AnonymousAuthService.ensureSession].
class AnonymousAuthResult {
  const AnonymousAuthResult({
    required this.status,
    this.message,
  });

  const AnonymousAuthResult.authenticated()
    : this(status: AnonymousAuthStatus.authenticated);

  const AnonymousAuthResult.reusedExisting()
    : this(status: AnonymousAuthStatus.reusedExisting);

  const AnonymousAuthResult.skippedMock()
    : this(status: AnonymousAuthStatus.skippedMock);

  const AnonymousAuthResult.rateLimited([String? message])
    : this(
        status: AnonymousAuthStatus.rateLimited,
        message:
            message ??
            'Too many new sessions were requested from this network. '
                'Please try again later, or continue with local-only tools.',
      );

  const AnonymousAuthResult.blocked([String? message])
    : this(
        status: AnonymousAuthStatus.blocked,
        message:
            message ??
            'Automatic session setup is currently unavailable. '
                'Please try again later, or continue with local-only tools.',
      );

  const AnonymousAuthResult.networkError([String? message])
    : this(
        status: AnonymousAuthStatus.networkError,
        message:
            message ??
            'Unable to reach the SAMANVAYA server. Check your connection and '
                'retry, or continue with local-only tools.',
      );

  final AnonymousAuthStatus status;
  final String? message;

  /// `true` when onboarding succeeded without a blocking error.
  bool get isSuccess =>
      status == AnonymousAuthStatus.authenticated ||
      status == AnonymousAuthStatus.reusedExisting ||
      status == AnonymousAuthStatus.skippedMock;
}

/// Coordinates OTP-free anonymous session creation safely on top of
/// Serverpod's [FlutterAuthSessionManager] and [AnonymousAuthController].
///
/// Guarantees:
/// - Never creates duplicate anonymous accounts on repeated taps or concurrent
///   calls (single-flight deduplication).
/// - Waits for any in-flight restored session validation before checking
///   authentication state so refreshing the browser reuses valid sessions.
/// - Reuses existing email or anonymous sessions without overwriting them.
/// - Never silently falls back to mocks or reports fake authentication success
///   when the server is unreachable or rate-limited.
class AnonymousAuthService {
  AnonymousAuthService({
    required this._isMockMode,
    required this._isAuthenticated,
    required this._performLogin,
    this._waitForSessionRestore,
    this._timeout = const Duration(seconds: 12),
  });

  /// Creates a service wired to the real generated Serverpod [sp.Client] and
  /// its built-in [AnonymousAuthController].
  factory AnonymousAuthService.fromClient({
    required sp.Client client,
    Future<void> Function()? waitForSessionRestore,
    Duration timeout = const Duration(seconds: 12),
  }) {
    return AnonymousAuthService(
      isMockMode: false,
      isAuthenticated: () => client.auth.isAuthenticated,
      waitForSessionRestore: waitForSessionRestore,
      timeout: timeout,
      performLogin: () async {
        Object? capturedError;
        final controller = AnonymousAuthController(
          client: client,
          onError: (error) {
            capturedError = error;
          },
        );
        try {
          await controller.login();
          if (controller.state == AnonymousAuthState.authenticated &&
              client.auth.isAuthenticated) {
            return const AnonymousAuthResult.authenticated();
          }
          final error = capturedError;
          if (error != null) {
            final text = error.toString().toLowerCase();
            if (text.contains('too many')) {
              return const AnonymousAuthResult.rateLimited();
            }
            if (text.contains('not allowed')) {
              return const AnonymousAuthResult.blocked();
            }
          }
          return const AnonymousAuthResult.networkError();
        } finally {
          controller.dispose();
        }
      },
    );
  }

  /// Creates a no-op service for explicit mock mode (`USE_MOCK_SERVICES=true`).
  factory AnonymousAuthService.mock() {
    return AnonymousAuthService(
      isMockMode: true,
      isAuthenticated: () => false,
      performLogin: () async => const AnonymousAuthResult.skippedMock(),
    );
  }

  final bool _isMockMode;
  final bool Function() _isAuthenticated;
  final Future<AnonymousAuthResult> Function() _performLogin;
  final Future<void> Function()? _waitForSessionRestore;
  final Duration _timeout;

  Future<AnonymousAuthResult>? _inFlight;

  /// Whether an anonymous login request is currently in flight.
  bool get isBusy => _inFlight != null;

  /// Ensures the device has a valid Serverpod session, creating an anonymous
  /// session only if none exists and deduplicating concurrent requests.
  Future<AnonymousAuthResult> ensureSession() {
    if (_isMockMode) {
      return Future<AnonymousAuthResult>.value(
        const AnonymousAuthResult.skippedMock(),
      );
    }

    final active = _inFlight;
    if (active != null) {
      return active;
    }

    if (_isAuthenticated()) {
      return Future<AnonymousAuthResult>.value(
        const AnonymousAuthResult.reusedExisting(),
      );
    }

    final future = _runEnsureSession();
    _inFlight = future;
    return future;
  }

  Future<AnonymousAuthResult> _runEnsureSession() async {
    try {
      final waitRestore = _waitForSessionRestore;
      if (waitRestore != null) {
        try {
          await waitRestore().timeout(const Duration(seconds: 3));
        } on TimeoutException {
          // Proceed carefully: re-check current auth state below.
        } on Exception {
          // Session validation errors are handled by Serverpod's session manager.
        }
      }

      if (_isAuthenticated()) {
        return const AnonymousAuthResult.reusedExisting();
      }

      return await _performLogin().timeout(_timeout);
    } on TimeoutException {
      return const AnonymousAuthResult.networkError(
        'Connecting to the SAMANVAYA server timed out. Check your connection '
        'and retry, or continue with local-only tools.',
      );
    } on Exception {
      return const AnonymousAuthResult.networkError();
    } finally {
      _inFlight = null;
    }
  }
}
