import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

import '../generated/protocol.dart';

/// Authenticated RPC endpoint for per-user saved AAC quick-communication
/// phrases (`quick_phrase` table).
///
/// Enforces server-derived ownership, field validation matching Flutter's
/// `QuickPhraseValidation`, canonical ordering, and a concurrency-safe limit of
/// 100 saved phrases per user.
class QuickPhraseEndpoint extends Endpoint {
  static const int maxLabelLength = 60;
  static const int maxPhraseTextLength = 300;
  static const int maxCategoryLength = 32;
  static const int maxLocaleLength = 16;
  static const int maxPhrasesPerUser = 100;

  static final RegExp _categoryPattern = RegExp(r'^[a-z0-9_-]+$');
  static final RegExp _bcp47Pattern = RegExp(
    r'^[a-zA-Z]{2,3}(-[a-zA-Z0-9]{2,8})*$',
  );

  @override
  bool get requireLogin => true;

  /// Lists the authenticated user's saved phrases, optionally filtered by
  /// [category], ordered by `isFavorite DESC`, `sortOrder ASC`, `id ASC`.
  Future<List<QuickPhrase>> listMyPhrases(
    Session session, {
    String? category,
  }) async {
    final authUserId = _requireAuthUserId(session);
    final normalizedCategory = _normalizeCategoryFilter(category);

    return QuickPhrase.db.find(
      session,
      where: (t) => normalizedCategory == null
          ? t.authUserId.equals(authUserId)
          : (t.authUserId.equals(authUserId) &
                t.category.equals(normalizedCategory)),
      orderByList: (t) => [
        t.isFavorite.desc(),
        t.sortOrder.asc(),
        t.id.asc(),
      ],
    );
  }

  /// Creates a new quick phrase for the authenticated user, enforcing the
  /// 100-phrase per-user limit atomically under a per-user advisory lock.
  Future<QuickPhrase> createPhrase(
    Session session,
    QuickPhraseInput input,
  ) async {
    final authUserId = _requireAuthUserId(session);
    final normalized = _validateAndNormalize(input);

    return session.db.transaction((tx) async {
      // Prevent phantom-read races when checking the per-user phrase cap.
      await session.db.unsafeExecute(
        'SELECT pg_advisory_xact_lock(hashtextextended(@lockKey, 0))',
        parameters: QueryParameters.named({
          'lockKey': 'quick_phrase:${authUserId.uuid}',
        }),
        transaction: tx,
      );

      final count = await QuickPhrase.db.count(
        session,
        where: (t) => t.authUserId.equals(authUserId),
        transaction: tx,
      );
      if (count >= maxPhrasesPerUser) {
        throw QuickPhraseApiLimitException(maxCount: maxPhrasesPerUser);
      }

      final now = DateTime.now().toUtc();
      return QuickPhrase.db.insertRow(
        session,
        QuickPhrase(
          authUserId: authUserId,
          label: normalized.label,
          phraseText: normalized.phraseText,
          category: normalized.category,
          locale: normalized.locale,
          sortOrder: normalized.sortOrder,
          isFavorite: normalized.isFavorite,
          createdAt: now,
          updatedAt: now,
        ),
        transaction: tx,
      );
    });
  }

  /// Updates an existing quick phrase owned by the authenticated user.
  ///
  /// Throws [QuickPhraseApiNotFoundException] when [id] does not exist or
  /// belongs to another user (never reveals cross-user existence).
  Future<QuickPhrase> updatePhrase(
    Session session,
    int id,
    QuickPhraseInput input,
  ) async {
    final authUserId = _requireAuthUserId(session);
    final normalized = _validateAndNormalize(input);

    return session.db.transaction((tx) async {
      final existing = await QuickPhrase.db.findFirstRow(
        session,
        where: (t) => t.id.equals(id) & t.authUserId.equals(authUserId),
        lockMode: LockMode.forUpdate,
        transaction: tx,
      );
      if (existing == null) {
        throw QuickPhraseApiNotFoundException(id: id);
      }

      final updated = existing.copyWith(
        label: normalized.label,
        phraseText: normalized.phraseText,
        category: normalized.category,
        locale: normalized.locale,
        sortOrder: normalized.sortOrder,
        isFavorite: normalized.isFavorite,
        updatedAt: DateTime.now().toUtc(),
      );

      return QuickPhrase.db.updateRow(
        session,
        updated,
        transaction: tx,
      );
    });
  }

  /// Deletes a quick phrase owned by the authenticated user.
  ///
  /// Throws [QuickPhraseApiNotFoundException] when [id] does not exist or
  /// belongs to another user.
  Future<void> deletePhrase(Session session, int id) async {
    final authUserId = _requireAuthUserId(session);

    await session.db.transaction((tx) async {
      final deleted = await QuickPhrase.db.deleteWhere(
        session,
        where: (t) => t.id.equals(id) & t.authUserId.equals(authUserId),
        transaction: tx,
      );
      if (deleted.isEmpty) {
        throw QuickPhraseApiNotFoundException(id: id);
      }
    });
  }

  UuidValue _requireAuthUserId(Session session) {
    final authUserId = session.authenticated?.authUserId;
    if (authUserId == null) {
      throw StateError('Authenticated user ID is required.');
    }
    return authUserId;
  }

  String? _normalizeCategoryFilter(String? category) {
    if (category == null) return null;
    final trimmed = category.trim().toLowerCase();
    if (trimmed.isEmpty) return null;
    if (trimmed.length > maxCategoryLength ||
        !_categoryPattern.hasMatch(trimmed)) {
      throw QuickPhraseApiValidationException(
        field: 'category',
        message:
            'Category must be 1-32 lowercase alphanumeric, "_" or "-" chars.',
      );
    }
    return trimmed;
  }

  QuickPhraseInput _validateAndNormalize(QuickPhraseInput input) {
    final label = input.label.trim();
    if (label.isEmpty || label.length > maxLabelLength) {
      throw QuickPhraseApiValidationException(
        field: 'label',
        message: 'Label must be between 1 and 60 characters.',
      );
    }

    final phraseText = input.phraseText.trim();
    if (phraseText.isEmpty || phraseText.length > maxPhraseTextLength) {
      throw QuickPhraseApiValidationException(
        field: 'phraseText',
        message: 'Phrase text must be between 1 and 300 characters.',
      );
    }

    final category = input.category.trim().toLowerCase();
    if (category.isEmpty ||
        category.length > maxCategoryLength ||
        !_categoryPattern.hasMatch(category)) {
      throw QuickPhraseApiValidationException(
        field: 'category',
        message:
            'Category must be 1-32 lowercase alphanumeric, "_" or "-" chars.',
      );
    }

    final locale = input.locale.trim();
    if (locale.isEmpty ||
        locale.length > maxLocaleLength ||
        !_bcp47Pattern.hasMatch(locale)) {
      throw QuickPhraseApiValidationException(
        field: 'locale',
        message: 'Locale must be a valid BCP-47 tag (max 16 chars).',
      );
    }

    if (input.sortOrder < 0) {
      throw QuickPhraseApiValidationException(
        field: 'sortOrder',
        message: 'Sort order must be 0 or greater.',
      );
    }

    return QuickPhraseInput(
      label: label,
      phraseText: phraseText,
      category: category,
      locale: locale,
      sortOrder: input.sortOrder,
      isFavorite: input.isFavorite,
    );
  }
}
