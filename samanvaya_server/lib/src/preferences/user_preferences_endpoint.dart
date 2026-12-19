import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

import '../generated/protocol.dart';

/// Authenticated RPC endpoint for per-user accessibility, sensory-friendly,
/// language, and alert delivery preferences.
///
/// Uses server-derived identity (`session.authenticated?.authUserId`) and
/// server-authoritative `version` optimistic concurrency.
class UserPreferencesEndpoint extends Endpoint {
  static const int maxLocaleLength = 16;
  static const double minTextScale = 0.8;
  static const double maxTextScale = 2.0;

  static final RegExp _bcp47Pattern = RegExp(
    r'^[a-zA-Z]{2,3}(-[a-zA-Z0-9]{2,8})*$',
  );

  @override
  bool get requireLogin => true;

  /// Returns the authenticated user's preferences row, creating a default row
  /// atomically (concurrency-safe) if one does not exist yet.
  Future<UserPreferences> getMyPreferences(Session session) async {
    final authUserId = _requireAuthUserId(session);
    return session.db.transaction((tx) async {
      return _ensureDefaultRow(session, authUserId, tx);
    });
  }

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
  Future<UserPreferencesSaveResult> saveMyPreferences(
    Session session,
    UserPreferencesInput input,
    int? expectedVersion,
  ) async {
    final authUserId = _requireAuthUserId(session);
    final normalized = _validateAndNormalize(input);

    return session.db.transaction((tx) async {
      final existing = await _findForUpdate(session, authUserId, tx);
      final now = DateTime.now().toUtc();

      if (existing == null) {
        if (expectedVersion != null) {
          final initialized = await _ensureDefaultRow(session, authUserId, tx);
          return UserPreferencesSaveResult(
            conflict: true,
            preferences: initialized,
          );
        }

        // Serialize concurrent first-time saves for the same user.
        final inserted = await _tryInsertInitialRow(
          session,
          authUserId,
          normalized,
          now,
          tx,
        );
        if (inserted != null) {
          return UserPreferencesSaveResult(
            conflict: false,
            preferences: inserted,
          );
        }

        final racedRow = await _findForUpdate(session, authUserId, tx);
        if (racedRow == null) {
          throw StateError(
            'Unable to load user preferences row after concurrent insert.',
          );
        }
        return UserPreferencesSaveResult(
          conflict: true,
          preferences: racedRow,
        );
      }

      if (expectedVersion == null || expectedVersion != existing.version) {
        return UserPreferencesSaveResult(
          conflict: true,
          preferences: existing,
        );
      }

      final updated = existing.copyWith(
        preferredLanguage: normalized.preferredLanguage,
        voiceLocale: normalized.voiceLocale,
        textScale: normalized.textScale,
        highContrast: normalized.highContrast,
        reduceMotion: normalized.reduceMotion,
        sensoryFriendlyMode: normalized.sensoryFriendlyMode,
        simplifiedLayout: normalized.simplifiedLayout,
        captionsEnabled: normalized.captionsEnabled,
        audioAlertsEnabled: normalized.audioAlertsEnabled,
        hapticAlertsEnabled: normalized.hapticAlertsEnabled,
        visualAlertsEnabled: normalized.visualAlertsEnabled,
        version: existing.version + 1,
        updatedAt: now,
      );

      final saved = await UserPreferences.db.updateRow(
        session,
        updated,
        transaction: tx,
      );
      return UserPreferencesSaveResult(
        conflict: false,
        preferences: saved,
      );
    });
  }

  /// Resets the authenticated user's preferences to accessible defaults using
  /// the same optimistic-concurrency check as [saveMyPreferences].
  Future<UserPreferencesSaveResult> resetMyPreferences(
    Session session,
    int? expectedVersion,
  ) {
    return saveMyPreferences(
      session,
      UserPreferencesInput(),
      expectedVersion,
    );
  }

  UuidValue _requireAuthUserId(Session session) {
    final authUserId = session.authenticated?.authUserId;
    if (authUserId == null) {
      throw StateError('Authenticated user ID is required.');
    }
    return authUserId;
  }

  Future<UserPreferences?> _findForUpdate(
    Session session,
    UuidValue authUserId,
    Transaction tx,
  ) {
    return UserPreferences.db.findFirstRow(
      session,
      where: (t) => t.authUserId.equals(authUserId),
      lockMode: LockMode.forUpdate,
      transaction: tx,
    );
  }

  Future<UserPreferences> _ensureDefaultRow(
    Session session,
    UuidValue authUserId,
    Transaction tx,
  ) async {
    await session.db.unsafeExecute(
      'INSERT INTO "user_preferences" ("authUserId") '
      'VALUES (@authUserId) '
      'ON CONFLICT ("authUserId") DO NOTHING',
      parameters: QueryParameters.named({'authUserId': authUserId.uuid}),
      transaction: tx,
    );
    final row = await _findForUpdate(session, authUserId, tx);
    if (row == null) {
      throw StateError('Failed to initialize default user preferences row.');
    }
    return row;
  }

  Future<UserPreferences?> _tryInsertInitialRow(
    Session session,
    UuidValue authUserId,
    UserPreferencesInput input,
    DateTime now,
    Transaction tx,
  ) async {
    final rowsAffected = await session.db.unsafeExecute(
      'INSERT INTO "user_preferences" ('
      '"authUserId", "preferredLanguage", "voiceLocale", "textScale", '
      '"highContrast", "reduceMotion", "sensoryFriendlyMode", '
      '"simplifiedLayout", "captionsEnabled", "audioAlertsEnabled", '
      '"hapticAlertsEnabled", "visualAlertsEnabled", '
      '"version", "createdAt", "updatedAt"'
      ') VALUES ('
      '@authUserId, @preferredLanguage, @voiceLocale, @textScale, '
      '@highContrast, @reduceMotion, @sensoryFriendlyMode, '
      '@simplifiedLayout, @captionsEnabled, @audioAlertsEnabled, '
      '@hapticAlertsEnabled, @visualAlertsEnabled, '
      '1, @now, @now'
      ') ON CONFLICT ("authUserId") DO NOTHING',
      parameters: QueryParameters.named({
        'authUserId': authUserId.uuid,
        'preferredLanguage': input.preferredLanguage,
        'voiceLocale': input.voiceLocale,
        'textScale': input.textScale,
        'highContrast': input.highContrast,
        'reduceMotion': input.reduceMotion,
        'sensoryFriendlyMode': input.sensoryFriendlyMode,
        'simplifiedLayout': input.simplifiedLayout,
        'captionsEnabled': input.captionsEnabled,
        'audioAlertsEnabled': input.audioAlertsEnabled,
        'hapticAlertsEnabled': input.hapticAlertsEnabled,
        'visualAlertsEnabled': input.visualAlertsEnabled,
        'now': now,
      }),
      transaction: tx,
    );
    if (rowsAffected == 0) {
      return null;
    }
    return _findForUpdate(session, authUserId, tx);
  }

  UserPreferencesInput _validateAndNormalize(UserPreferencesInput input) {
    final normalizedLanguage = input.preferredLanguage.trim();
    if (normalizedLanguage.isEmpty ||
        normalizedLanguage.length > maxLocaleLength ||
        !_bcp47Pattern.hasMatch(normalizedLanguage)) {
      throw UserPreferencesValidationException(
        field: 'preferredLanguage',
        message: 'Must be a non-empty BCP-47 language tag (max 16 chars).',
      );
    }

    String? normalizedVoiceLocale;
    final rawVoiceLocale = input.voiceLocale;
    if (rawVoiceLocale != null) {
      final trimmed = rawVoiceLocale.trim();
      if (trimmed.isNotEmpty) {
        if (trimmed.length > maxLocaleLength ||
            !_bcp47Pattern.hasMatch(trimmed)) {
          throw UserPreferencesValidationException(
            field: 'voiceLocale',
            message: 'Must be a valid BCP-47 language tag (max 16 chars).',
          );
        }
        normalizedVoiceLocale = trimmed;
      }
    }

    if (input.textScale.isNaN ||
        input.textScale.isInfinite ||
        input.textScale < minTextScale ||
        input.textScale > maxTextScale) {
      throw UserPreferencesValidationException(
        field: 'textScale',
        message: 'Must be a finite number between 0.8 and 2.0.',
      );
    }

    return UserPreferencesInput(
      preferredLanguage: normalizedLanguage,
      voiceLocale: normalizedVoiceLocale,
      textScale: input.textScale,
      highContrast: input.highContrast,
      reduceMotion: input.reduceMotion,
      sensoryFriendlyMode: input.sensoryFriendlyMode,
      simplifiedLayout: input.simplifiedLayout,
      captionsEnabled: input.captionsEnabled,
      audioAlertsEnabled: input.audioAlertsEnabled,
      hapticAlertsEnabled: input.hapticAlertsEnabled,
      visualAlertsEnabled: input.visualAlertsEnabled,
    );
  }
}
