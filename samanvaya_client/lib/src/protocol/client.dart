/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'package:http/http.dart' as _i85jenna;
import 'package:samanvaya_client/src/protocol/geocoding/geocoding_search_request.dart'
    as _ipu8hjm1;
import 'package:samanvaya_client/src/protocol/geocoding/geocoding_search_response.dart'
    as _irfg5yom;
import 'package:samanvaya_client/src/protocol/greetings/greeting.dart'
    as _idxzvkcb;
import 'package:samanvaya_client/src/protocol/preferences/user_preferences.dart'
    as _ij43xkz9;
import 'package:samanvaya_client/src/protocol/preferences/user_preferences_input.dart'
    as _ivm9yccd;
import 'package:samanvaya_client/src/protocol/preferences/user_preferences_save_result.dart'
    as _ic6r0wp2;
import 'package:samanvaya_client/src/protocol/quick_phrases/quick_phrase.dart'
    as _igtkzr7e;
import 'package:samanvaya_client/src/protocol/quick_phrases/quick_phrase_input.dart'
    as _ib4v9scy;
import 'package:samanvaya_client/src/protocol/routing/route_request.dart'
    as _ifmqk2q0;
import 'package:samanvaya_client/src/protocol/routing/route_response.dart'
    as _i58qjqgl;
import 'package:serverpod_auth_core_client/serverpod_auth_core_client.dart'
    as _iacc;
import 'package:serverpod_auth_idp_client/serverpod_auth_idp_client.dart'
    as _iaic;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'protocol.dart' as _il2as5qe;

/// Exposes Serverpod's built-in anonymous identity provider so first-time users
/// can complete onboarding without email, password, or OTP while still
/// receiving individual authenticated JWT sessions.
///
/// Account creation is rate-limited per IP address via `AnonymousIdpConfig`
/// in `lib/server.dart`. Existing email authentication (`EmailIdpEndpoint`)
/// remains available as an optional account feature.
/// {@category Endpoint}
class EndpointAnonymousIdp extends _iaic.EndpointAnonymousIdpBase {
  EndpointAnonymousIdp(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'anonymousIdp';

  /// Creates a new anonymous account and returns its session.
  ///
  /// Invokes the [AnonymousIdp.beforeAnonymousAccount] callback if configured,
  /// which may prevent account creation if the endpoint is protected.
  @override
  _ida.Future<_iacc.AuthSuccess> login({String? token}) =>
      caller.callServerEndpoint<_iacc.AuthSuccess>(
        'anonymousIdp',
        'login',
        {'token': token},
      );
}

/// By extending [EmailOtpIdpBaseEndpoint], the email identity provider
/// endpoints, including the passwordless sign-in with one-time passwords, are
/// made available on the server and enable the corresponding sign-in widget on
/// the client.
///
/// Extend [EmailIdpBaseEndpoint] instead for the password based sign-in only.
/// {@category Endpoint}
class EndpointEmailIdp extends _iaic.EndpointEmailOtpIdpBase {
  EndpointEmailIdp(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'emailIdp';

  /// Starts a passwordless login by sending a one-time password to [email].
  ///
  /// The code is sent whether or not an account is registered for the email.
  /// If none is, verifying the code lets the user create a new account.
  ///
  /// Always returns a login request ID, which must be passed to
  /// [verifyOtpLoginCode] together with the one-time password.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.policyViolation] if the email is
  ///   not valid.
  /// - [EmailAccountRequestExceptionReason.tooManyAttempts] if too many
  ///   one-time passwords have been requested for the email.
  @override
  _ida.Future<_isc.UuidValue> startOtpLogin({required String email}) =>
      caller.callServerEndpoint<_isc.UuidValue>(
        'emailIdp',
        'startOtpLogin',
        {'email': email},
      );

  /// Verifies a one-time password and returns a token to complete the login.
  ///
  /// If [EmailAccountOtpVerificationResult.accountExists] is `true`, pass the
  /// token to [finishOtpLogin] to sign in. Otherwise, have the user accept the
  /// terms (and optionally set a password if
  /// [EmailAccountOtpVerificationResult.allowPassword] is `true`) and pass it
  /// to [finishOtpRegistration] to create the account.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.expired] if the login request has
  ///   already expired.
  /// - [EmailAccountRequestExceptionReason.tooManyAttempts] if the user has
  ///   made too many attempts to verify the code.
  /// - [EmailAccountRequestExceptionReason.invalid] if no request exists for
  ///   the given [otpLoginRequestId] or [verificationCode] is invalid.
  @override
  _ida.Future<_iaic.EmailAccountOtpVerificationResult> verifyOtpLoginCode({
    required _isc.UuidValue otpLoginRequestId,
    required String verificationCode,
  }) => caller.callServerEndpoint<_iaic.EmailAccountOtpVerificationResult>(
    'emailIdp',
    'verifyOtpLoginCode',
    {
      'otpLoginRequestId': otpLoginRequestId,
      'verificationCode': verificationCode,
    },
  );

  /// Completes a passwordless login for an existing account and returns a new
  /// session.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.expired] if the login request has
  ///   already expired.
  /// - [EmailAccountRequestExceptionReason.invalid] if the [otpLoginToken] is
  ///   invalid or no account exists for the email.
  ///
  /// Throws an [AuthUserBlockedException] if the auth user is blocked.
  @override
  _ida.Future<_iacc.AuthSuccess> finishOtpLogin({
    required String otpLoginToken,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'emailIdp',
    'finishOtpLogin',
    {'otpLoginToken': otpLoginToken},
  );

  /// Completes a passwordless login for an email without an account, by
  /// creating a new auth user with a profile and attaching the verified email
  /// to it.
  ///
  /// Must only be called after the user accepted the terms. The [password] is
  /// optional, and may only be set if
  /// [EmailAccountOtpVerificationResult.allowPassword] was `true`.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.expired] if the login request has
  ///   already expired.
  /// - [EmailAccountRequestExceptionReason.policyViolation] if a password is
  ///   given but not allowed, or it does not comply with the password policy.
  /// - [EmailAccountRequestExceptionReason.invalid] if the [otpLoginToken] is
  ///   invalid or an account already exists for the email.
  ///
  /// Returns a session for the newly created user.
  @override
  _ida.Future<_iacc.AuthSuccess> finishOtpRegistration({
    required String otpLoginToken,
    String? password,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'emailIdp',
    'finishOtpRegistration',
    {
      'otpLoginToken': otpLoginToken,
      'password': password,
    },
  );

  /// Logs in the user and returns a new session.
  ///
  /// Throws an [EmailAccountLoginException] in case of errors, with reason:
  /// - [EmailAccountLoginExceptionReason.invalidCredentials] if the email or
  ///   password is incorrect.
  /// - [EmailAccountLoginExceptionReason.tooManyAttempts] if there have been
  ///   too many failed login attempts.
  ///
  /// Throws an [AuthUserBlockedException] if the auth user is blocked.
  @override
  _ida.Future<_iacc.AuthSuccess> login({
    required String email,
    required String password,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'emailIdp',
    'login',
    {
      'email': email,
      'password': password,
    },
  );

  /// Starts the registration for a new user account with an email-based login
  /// associated to it.
  ///
  /// Upon successful completion of this method, an email will have been
  /// sent to [email] with a verification link, which the user must open to
  /// complete the registration.
  ///
  /// Returns an account request ID, which can be used to complete the
  /// registration. If the email is already registered, the returned ID will not
  /// be valid.
  ///
  /// Throws an [EmailAccountRequestException] with reason
  /// [EmailAccountRequestExceptionReason.tooManyAttempts] if too many
  /// registrations have been started for [email] within the configured
  /// timeframe.
  @override
  _ida.Future<_isc.UuidValue> startRegistration({required String email}) =>
      caller.callServerEndpoint<_isc.UuidValue>(
        'emailIdp',
        'startRegistration',
        {'email': email},
      );

  /// Verifies an account request code and returns a token
  /// that can be used to complete the account creation.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.expired] if the account request has
  ///   already expired.
  /// - [EmailAccountRequestExceptionReason.policyViolation] if the password
  ///   does not comply with the password policy.
  /// - [EmailAccountRequestExceptionReason.invalid] if no request exists
  ///   for the given [accountRequestId] or [verificationCode] is invalid.
  @override
  _ida.Future<String> verifyRegistrationCode({
    required _isc.UuidValue accountRequestId,
    required String verificationCode,
  }) => caller.callServerEndpoint<String>(
    'emailIdp',
    'verifyRegistrationCode',
    {
      'accountRequestId': accountRequestId,
      'verificationCode': verificationCode,
    },
  );

  /// Completes a new account registration, creating a new auth user with a
  /// profile and attaching the given email account to it.
  ///
  /// Throws an [EmailAccountRequestException] in case of errors, with reason:
  /// - [EmailAccountRequestExceptionReason.expired] if the account request has
  ///   already expired.
  /// - [EmailAccountRequestExceptionReason.policyViolation] if the password
  ///   does not comply with the password policy.
  /// - [EmailAccountRequestExceptionReason.invalid] if the [registrationToken]
  ///   is invalid.
  ///
  /// Throws an [AuthUserBlockedException] if the auth user is blocked.
  ///
  /// Returns a session for the newly created user.
  @override
  _ida.Future<_iacc.AuthSuccess> finishRegistration({
    required String registrationToken,
    required String password,
  }) => caller.callServerEndpoint<_iacc.AuthSuccess>(
    'emailIdp',
    'finishRegistration',
    {
      'registrationToken': registrationToken,
      'password': password,
    },
  );

  /// Requests a password reset for [email].
  ///
  /// If the email address is registered, an email with reset instructions will
  /// be send out. If the email is unknown, this method will have no effect.
  ///
  /// Always returns a password reset request ID, which can be used to complete
  /// the reset. If the email is not registered, the returned ID will not be
  /// valid.
  ///
  /// Throws an [EmailAccountPasswordResetException] in case of errors, with reason:
  /// - [EmailAccountPasswordResetExceptionReason.tooManyAttempts] if the user has
  ///   made too many attempts trying to request a password reset.
  ///
  @override
  _ida.Future<_isc.UuidValue> startPasswordReset({required String email}) =>
      caller.callServerEndpoint<_isc.UuidValue>(
        'emailIdp',
        'startPasswordReset',
        {'email': email},
      );

  /// Verifies a password reset code and returns a finishPasswordResetToken
  /// that can be used to finish the password reset.
  ///
  /// Throws an [EmailAccountPasswordResetException] in case of errors, with reason:
  /// - [EmailAccountPasswordResetExceptionReason.expired] if the password reset
  ///   request has already expired.
  /// - [EmailAccountPasswordResetExceptionReason.tooManyAttempts] if the user has
  ///   made too many attempts trying to verify the password reset.
  /// - [EmailAccountPasswordResetExceptionReason.invalid] if no request exists
  ///   for the given [passwordResetRequestId] or [verificationCode] is invalid.
  ///
  /// If multiple steps are required to complete the password reset, this endpoint
  /// should be overridden to return credentials for the next step instead
  /// of the credentials for setting the password.
  @override
  _ida.Future<String> verifyPasswordResetCode({
    required _isc.UuidValue passwordResetRequestId,
    required String verificationCode,
  }) => caller.callServerEndpoint<String>(
    'emailIdp',
    'verifyPasswordResetCode',
    {
      'passwordResetRequestId': passwordResetRequestId,
      'verificationCode': verificationCode,
    },
  );

  /// Completes a password reset request by setting a new password.
  ///
  /// The [verificationCode] returned from [verifyPasswordResetCode] is used to
  /// validate the password reset request.
  ///
  /// Throws an [EmailAccountPasswordResetException] in case of errors, with reason:
  /// - [EmailAccountPasswordResetExceptionReason.expired] if the password reset
  ///   request has already expired.
  /// - [EmailAccountPasswordResetExceptionReason.policyViolation] if the new
  ///   password does not comply with the password policy.
  /// - [EmailAccountPasswordResetExceptionReason.invalid] if no request exists
  ///   for the given [passwordResetRequestId] or [verificationCode] is invalid.
  ///
  /// Throws an [AuthUserBlockedException] if the auth user is blocked.
  @override
  _ida.Future<void> finishPasswordReset({
    required String finishPasswordResetToken,
    required String newPassword,
  }) => caller.callServerEndpoint<void>(
    'emailIdp',
    'finishPasswordReset',
    {
      'finishPasswordResetToken': finishPasswordResetToken,
      'newPassword': newPassword,
    },
  );

  @override
  _ida.Future<bool> hasAccount() => caller.callServerEndpoint<bool>(
    'emailIdp',
    'hasAccount',
    {},
  );
}

/// By extending [RefreshJwtTokensEndpoint], the JWT token refresh endpoint
/// is made available on the server and enables automatic token refresh on the client.
/// {@category Endpoint}
class EndpointJwtRefresh extends _iacc.EndpointRefreshJwtTokens {
  EndpointJwtRefresh(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'jwtRefresh';

  /// Creates a new token pair for the given [refreshToken].
  ///
  /// If [refreshToken] is omitted, cookie-mode web clients fall back to the
  /// configured HttpOnly refresh cookie. When neither source is present this
  /// throws [RefreshTokenNotFoundException], the same public "no usable refresh
  /// credential" exception used for unknown refresh tokens.
  ///
  /// Can throw the following exceptions:
  /// -[RefreshTokenMalformedException]: refresh token is malformed and could
  ///   not be parsed. Not expected to happen for tokens issued by the server.
  /// -[RefreshTokenNotFoundException]: refresh token is unknown to the server.
  ///   Either the token was deleted or generated by a different server.
  /// -[RefreshTokenExpiredException]: refresh token has expired. Will happen
  ///   only if it has not been used within configured `refreshTokenLifetime`.
  /// -[RefreshTokenInvalidSecretException]: refresh token is incorrect, meaning
  ///   it does not refer to the current secret refresh token. This indicates
  ///   either a malfunctioning client or a malicious attempt by someone who has
  ///   obtained the refresh token. In this case the underlying refresh token
  ///   will be deleted, and access to it will expire fully when the last access
  ///   token is elapsed.
  ///
  /// This endpoint is unauthenticated, meaning the client won't include any
  /// authentication information with the call.
  @override
  _ida.Future<_iacc.AuthSuccess> refreshAccessToken({String? refreshToken}) =>
      caller.callServerEndpoint<_iacc.AuthSuccess>(
        'jwtRefresh',
        'refreshAccessToken',
        {'refreshToken': refreshToken},
        authenticated: false,
      );
}

/// Authenticated RPC endpoint for explicit destination search using
/// OpenRouteService Pelias (`/geocode/search`).
///
/// Security & privacy invariants:
/// - Requires authentication (`requireLogin => true`).
/// - Reuses server-side managed secret `openRouteServiceApiKey`.
/// - Never persists search queries, coordinates, or results in PostgreSQL.
/// - Never logs search queries, coordinates, API keys, or upstream payloads.
/// - Uses per-user AND per-process global quota limits (documenting that
///   multi-instance deployments need a distributed backing store).
/// {@category Endpoint}
class EndpointGeocoding extends _isc.EndpointRef {
  EndpointGeocoding(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'geocoding';

  /// Performs an explicit destination search (no keystroke autocomplete).
  _ida.Future<_irfg5yom.GeocodingSearchResponse> searchPlaces(
    _ipu8hjm1.GeocodingSearchRequest request,
  ) => caller.callServerEndpoint<_irfg5yom.GeocodingSearchResponse>(
    'geocoding',
    'searchPlaces',
    {'request': request},
  );
}

/// This is an example endpoint that returns a greeting message through
/// its [hello] method.
/// {@category Endpoint}
class EndpointGreeting extends _isc.EndpointRef {
  EndpointGreeting(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'greeting';

  /// Returns a personalized greeting message: "Hello {name}".
  _ida.Future<_idxzvkcb.Greeting> hello(String name) =>
      caller.callServerEndpoint<_idxzvkcb.Greeting>(
        'greeting',
        'hello',
        {'name': name},
      );
}

/// Authenticated RPC endpoint for per-user accessibility, sensory-friendly,
/// language, and alert delivery preferences.
///
/// Uses server-derived identity (`session.authenticated?.authUserId`) and
/// server-authoritative `version` optimistic concurrency.
/// {@category Endpoint}
class EndpointUserPreferences extends _isc.EndpointRef {
  EndpointUserPreferences(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'userPreferences';

  /// Returns the authenticated user's preferences row, creating a default row
  /// atomically (concurrency-safe) if one does not exist yet.
  _ida.Future<_ij43xkz9.UserPreferences> getMyPreferences() =>
      caller.callServerEndpoint<_ij43xkz9.UserPreferences>(
        'userPreferences',
        'getMyPreferences',
        {},
      );

  /// Validates and saves [input] using optimistic concurrency on
  /// [expectedVersion].
  ///
  /// - When no row exists and [expectedVersion] is `null`: inserts at
  ///   `version = 1` and returns `conflict: false`.
  /// - When no row exists and [expectedVersion] is non-null: initializes the
  ///   default row at `version = 1` and returns `conflict: true` without
  ///   overwriting.
  /// - When a row exists and [expectedVersion] matches `current.version`:
  ///   atomically updates and increments `version`, returning `conflict: false`.
  /// - When a row exists and [expectedVersion] is `null` or stale: leaves the
  ///   server row untouched and returns `conflict: true` with the latest row.
  _ida.Future<_ic6r0wp2.UserPreferencesSaveResult> saveMyPreferences(
    _ivm9yccd.UserPreferencesInput input,
    int? expectedVersion,
  ) => caller.callServerEndpoint<_ic6r0wp2.UserPreferencesSaveResult>(
    'userPreferences',
    'saveMyPreferences',
    {
      'input': input,
      'expectedVersion': expectedVersion,
    },
  );

  /// Resets the authenticated user's preferences to accessible defaults using
  /// the same optimistic-concurrency check as [saveMyPreferences].
  _ida.Future<_ic6r0wp2.UserPreferencesSaveResult> resetMyPreferences(
    int? expectedVersion,
  ) => caller.callServerEndpoint<_ic6r0wp2.UserPreferencesSaveResult>(
    'userPreferences',
    'resetMyPreferences',
    {'expectedVersion': expectedVersion},
  );
}

/// Authenticated RPC endpoint for per-user saved AAC quick-communication
/// phrases (`quick_phrase` table).
///
/// Enforces server-derived ownership, field validation matching Flutter's
/// `QuickPhraseValidation`, canonical ordering, and a concurrency-safe limit of
/// 100 saved phrases per user.
/// {@category Endpoint}
class EndpointQuickPhrase extends _isc.EndpointRef {
  EndpointQuickPhrase(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'quickPhrase';

  /// Lists the authenticated user's saved phrases, optionally filtered by
  /// [category], ordered by `isFavorite DESC`, `sortOrder ASC`, `id ASC`.
  _ida.Future<List<_igtkzr7e.QuickPhrase>> listMyPhrases({String? category}) =>
      caller.callServerEndpoint<List<_igtkzr7e.QuickPhrase>>(
        'quickPhrase',
        'listMyPhrases',
        {'category': category},
      );

  /// Creates a new quick phrase for the authenticated user, enforcing the
  /// 100-phrase per-user limit atomically under a per-user advisory lock.
  _ida.Future<_igtkzr7e.QuickPhrase> createPhrase(
    _ib4v9scy.QuickPhraseInput input,
  ) => caller.callServerEndpoint<_igtkzr7e.QuickPhrase>(
    'quickPhrase',
    'createPhrase',
    {'input': input},
  );

  /// Updates an existing quick phrase owned by the authenticated user.
  ///
  /// Throws [QuickPhraseApiNotFoundException] when [id] does not exist or
  /// belongs to another user (never reveals cross-user existence).
  _ida.Future<_igtkzr7e.QuickPhrase> updatePhrase(
    int id,
    _ib4v9scy.QuickPhraseInput input,
  ) => caller.callServerEndpoint<_igtkzr7e.QuickPhrase>(
    'quickPhrase',
    'updatePhrase',
    {
      'id': id,
      'input': input,
    },
  );

  /// Deletes a quick phrase owned by the authenticated user.
  ///
  /// Throws [QuickPhraseApiNotFoundException] when [id] does not exist or
  /// belongs to another user.
  _ida.Future<void> deletePhrase(int id) => caller.callServerEndpoint<void>(
    'quickPhrase',
    'deletePhrase',
    {'id': id},
  );
}

/// Authenticated RPC endpoint for pedestrian and wheelchair-oriented routing.
///
/// Security & privacy invariants:
/// - Requires authentication (`requireLogin => true`) to protect the shared
///   routing quota.
/// - Reads `openRouteServiceApiKey` exclusively from server-side managed
///   secrets (`session.passwords['openRouteServiceApiKey']` /
///   `SERVERPOD_PASSWORD_openRouteServiceApiKey`).
/// - Never persists GPS coordinates, destinations, or route history.
/// - Never logs raw coordinates, destinations, API keys, or upstream payloads.
///   Framework-level `serverpod_session_log` records only endpoint/method/user/
///   timing metadata — do NOT log `request` arguments here.
/// {@category Endpoint}
class EndpointRouting extends _isc.EndpointRef {
  EndpointRouting(_isc.EndpointCaller caller) : super(caller);

  @override
  String get name => 'routing';

  /// Computes an ephemeral walking or wheelchair-oriented route between
  /// `request.origin` and `request.destination`.
  _ida.Future<_i58qjqgl.RouteResponse> computeRoute(
    _ifmqk2q0.RouteRequest request,
  ) => caller.callServerEndpoint<_i58qjqgl.RouteResponse>(
    'routing',
    'computeRoute',
    {'request': request},
  );
}

class Modules {
  Modules(Client client) : _client = client;

  final Client _client;

  late final _iaic.Caller serverpod_auth_idp = _iaic.Caller(_client);

  late final _iacc.Caller serverpod_auth_core = _iacc.Caller(_client);
}

class Client extends _isc.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _isc.MethodCallContext,
      Object,
      StackTrace,
    )?
    onFailedCall,
    Function(_isc.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
    _i85jenna.Client? httpClientOverride,
  }) : super(
         host,
         _il2as5qe.Protocol(),
         securityContext: securityContext,
         streamingConnectionTimeout: streamingConnectionTimeout,
         connectionTimeout: connectionTimeout,
         onFailedCall: onFailedCall,
         onSucceededCall: onSucceededCall,
         disconnectStreamsOnLostInternetConnection:
             disconnectStreamsOnLostInternetConnection,
         httpClientOverride: httpClientOverride,
       );

  late final EndpointAnonymousIdp anonymousIdp = EndpointAnonymousIdp(this);

  late final EndpointEmailIdp emailIdp = EndpointEmailIdp(this);

  late final EndpointJwtRefresh jwtRefresh = EndpointJwtRefresh(this);

  late final EndpointGeocoding geocoding = EndpointGeocoding(this);

  late final EndpointGreeting greeting = EndpointGreeting(this);

  late final EndpointUserPreferences userPreferences = EndpointUserPreferences(
    this,
  );

  late final EndpointQuickPhrase quickPhrase = EndpointQuickPhrase(this);

  late final EndpointRouting routing = EndpointRouting(this);

  late final Modules modules = Modules(this);

  @override
  Map<String, _isc.EndpointRef> get endpointRefLookup => {
    'anonymousIdp': anonymousIdp,
    'emailIdp': emailIdp,
    'jwtRefresh': jwtRefresh,
    'geocoding': geocoding,
    'greeting': greeting,
    'userPreferences': userPreferences,
    'quickPhrase': quickPhrase,
    'routing': routing,
  };

  @override
  Map<String, _isc.ModuleEndpointCaller> get moduleLookup => {
    'serverpod_auth_idp': modules.serverpod_auth_idp,
    'serverpod_auth_core': modules.serverpod_auth_core,
  };
}
