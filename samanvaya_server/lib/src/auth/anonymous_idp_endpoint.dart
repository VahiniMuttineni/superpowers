import 'package:serverpod_auth_idp_server/providers/anonymous.dart';

/// Exposes Serverpod's built-in anonymous identity provider so first-time users
/// can complete onboarding without email, password, or OTP while still
/// receiving individual authenticated JWT sessions.
///
/// Account creation is rate-limited per IP address via `AnonymousIdpConfig`
/// in `lib/server.dart`. Existing email authentication (`EmailIdpEndpoint`)
/// remains available as an optional account feature.
class AnonymousIdpEndpoint extends AnonymousIdpBaseEndpoint {}
