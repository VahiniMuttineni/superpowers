import 'package:flutter/foundation.dart';

/// Shared validation rules for AAC quick phrases matching
/// `docs/database_contracts.md`.
abstract final class QuickPhraseValidation {
  static const int maxLabelLength = 60;
  static const int maxPhraseTextLength = 300;
  static const int maxCategoryLength = 32;
  static const int maxLocaleLength = 16;
  static const int maxPhrasesPerUser = 100;

  static final RegExp _categoryPattern = RegExp(r'^[a-z0-9_-]+$');
  static final RegExp _bcp47Pattern = RegExp(
    r'^[a-zA-Z]{2,3}(-[a-zA-Z0-9]{2,8})*$',
  );

  /// Validates and normalizes a [QuickPhraseDraft].
  ///
  /// Throws [QuickPhraseValidationException] if any field is invalid.
  static QuickPhraseDraft validateAndNormalize(QuickPhraseDraft draft) {
    final label = draft.label.trim();
    if (label.isEmpty || label.length > maxLabelLength) {
      throw const QuickPhraseValidationException(
        field: 'label',
        message: 'Label must be between 1 and 60 characters.',
      );
    }

    final phraseText = draft.phraseText.trim();
    if (phraseText.isEmpty || phraseText.length > maxPhraseTextLength) {
      throw const QuickPhraseValidationException(
        field: 'phraseText',
        message: 'Phrase text must be between 1 and 300 characters.',
      );
    }

    final category = draft.category.trim().toLowerCase();
    if (category.isEmpty ||
        category.length > maxCategoryLength ||
        !_categoryPattern.hasMatch(category)) {
      throw const QuickPhraseValidationException(
        field: 'category',
        message:
            'Category must be 1-32 lowercase alphanumeric, "_" or "-" chars.',
      );
    }

    final locale = draft.locale.trim();
    if (locale.isEmpty ||
        locale.length > maxLocaleLength ||
        !_bcp47Pattern.hasMatch(locale)) {
      throw const QuickPhraseValidationException(
        field: 'locale',
        message: 'Locale must be a valid BCP-47 tag (max 16 chars).',
      );
    }

    if (draft.sortOrder < 0) {
      throw const QuickPhraseValidationException(
        field: 'sortOrder',
        message: 'Sort order must be 0 or greater.',
      );
    }

    return QuickPhraseDraft(
      label: label,
      phraseText: phraseText,
      category: category,
      locale: locale,
      sortOrder: draft.sortOrder,
      isFavorite: draft.isFavorite,
    );
  }

  /// Canonical phrase ordering: `isFavorite DESC`, `sortOrder ASC`, `id ASC`.
  static int compareItems(QuickPhraseItem a, QuickPhraseItem b) {
    if (a.isFavorite != b.isFavorite) {
      return a.isFavorite ? -1 : 1;
    }
    final orderCompare = a.sortOrder.compareTo(b.sortOrder);
    if (orderCompare != 0) {
      return orderCompare;
    }
    return a.id.compareTo(b.id);
  }
}

/// Exception thrown when a quick-phrase draft fails validation.
class QuickPhraseValidationException implements Exception {
  const QuickPhraseValidationException({
    required this.field,
    required this.message,
  });

  final String field;
  final String message;

  @override
  String toString() => 'QuickPhraseValidationException($field): $message';
}

/// Exception thrown when attempting to update or delete a missing phrase.
class QuickPhraseNotFoundException implements Exception {
  const QuickPhraseNotFoundException(this.id);

  final int id;

  @override
  String toString() => 'QuickPhraseNotFoundException: phrase $id not found.';
}

/// Exception thrown when a user exceeds the MVP per-user phrase limit.
class QuickPhraseLimitException implements Exception {
  const QuickPhraseLimitException(this.maxCount);

  final int maxCount;

  @override
  String toString() =>
      'QuickPhraseLimitException: maximum of $maxCount saved phrases reached.';
}

/// Editable input fields for creating or updating an AAC quick phrase.
@immutable
class QuickPhraseDraft {
  const QuickPhraseDraft({
    required this.label,
    required this.phraseText,
    this.category = 'general',
    this.locale = 'en',
    this.sortOrder = 0,
    this.isFavorite = false,
  });

  final String label;
  final String phraseText;
  final String category;
  final String locale;
  final int sortOrder;
  final bool isFavorite;
}

/// Client representation of a saved AAC communication phrase.
@immutable
class QuickPhraseItem {
  const QuickPhraseItem({
    required this.id,
    required this.label,
    required this.phraseText,
    this.category = 'general',
    this.locale = 'en',
    this.sortOrder = 0,
    this.isFavorite = false,
    this.isSynced = false,
  });

  final int id;
  final String label;
  final String phraseText;
  final String category;
  final String locale;
  final int sortOrder;
  final bool isFavorite;
  final bool isSynced;

  QuickPhraseItem copyWith({
    int? id,
    String? label,
    String? phraseText,
    String? category,
    String? locale,
    int? sortOrder,
    bool? isFavorite,
    bool? isSynced,
  }) {
    return QuickPhraseItem(
      id: id ?? this.id,
      label: label ?? this.label,
      phraseText: phraseText ?? this.phraseText,
      category: category ?? this.category,
      locale: locale ?? this.locale,
      sortOrder: sortOrder ?? this.sortOrder,
      isFavorite: isFavorite ?? this.isFavorite,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}

/// Contract for managing saved AAC quick phrases (backed by Serverpod
/// `QuickPhraseEndpoint` when authenticated and local storage when offline).
abstract interface class QuickPhraseService {
  ValueListenable<List<QuickPhraseItem>> get phrases;

  Future<void> load({String? category});
  Future<QuickPhraseItem> add(QuickPhraseDraft draft);
  Future<QuickPhraseItem> update(int id, QuickPhraseDraft draft);
  Future<void> remove(int id);

  /// Releases resources owned by this service.
  void dispose();
}
