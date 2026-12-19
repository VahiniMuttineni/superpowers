import 'package:flutter/foundation.dart';

import 'quick_phrase_service.dart';

/// In-memory [QuickPhraseService] seeded with starter English AAC phrases for
/// offline/guest development and tests without a Serverpod backend.
class MockQuickPhraseService implements QuickPhraseService {
  MockQuickPhraseService({List<QuickPhraseItem>? seedPhrases})
    : _items = List<QuickPhraseItem>.of(seedPhrases ?? defaultStarterPhrases),
      _notifier = ValueNotifier<List<QuickPhraseItem>>(const []) {
    _nextId = _items.isEmpty
        ? 1
        : _items.map((item) => item.id).reduce((a, b) => a > b ? a : b) + 1;
    _publish();
  }

  /// Starter English AAC phrases shown before a user customizes their board.
  static const List<QuickPhraseItem> defaultStarterPhrases = [
    QuickPhraseItem(
      id: 1,
      label: 'Need Help',
      phraseText: 'Excuse me, could you please help me?',
      category: 'needs',
      sortOrder: 0,
      isFavorite: true,
    ),
    QuickPhraseItem(
      id: 2,
      label: 'Please Repeat',
      phraseText: 'Could you please repeat that slowly?',
      category: 'greetings',
      sortOrder: 1,
      isFavorite: true,
    ),
    QuickPhraseItem(
      id: 3,
      label: 'Hello',
      phraseText: 'Hello! Nice to meet you.',
      category: 'greetings',
      sortOrder: 2,
    ),
    QuickPhraseItem(
      id: 4,
      label: 'Thank You',
      phraseText: 'Thank you very much.',
      category: 'greetings',
      sortOrder: 3,
    ),
    QuickPhraseItem(
      id: 5,
      label: 'Water',
      phraseText: 'I would like some water, please.',
      category: 'needs',
      sortOrder: 4,
    ),
    QuickPhraseItem(
      id: 6,
      label: 'Urgent',
      phraseText: 'I need urgent assistance right now.',
      category: 'urgent',
      sortOrder: 5,
    ),
  ];

  final List<QuickPhraseItem> _items;
  final ValueNotifier<List<QuickPhraseItem>> _notifier;
  int _nextId = 1;
  String? _activeCategory;

  @override
  ValueListenable<List<QuickPhraseItem>> get phrases => _notifier;

  @override
  Future<void> load({String? category}) async {
    final trimmed = category?.trim().toLowerCase();
    _activeCategory = (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    _publish();
  }

  @override
  Future<QuickPhraseItem> add(QuickPhraseDraft draft) async {
    if (_items.length >= QuickPhraseValidation.maxPhrasesPerUser) {
      throw const QuickPhraseLimitException(
        QuickPhraseValidation.maxPhrasesPerUser,
      );
    }

    final normalized = QuickPhraseValidation.validateAndNormalize(draft);
    final created = QuickPhraseItem(
      id: _nextId++,
      label: normalized.label,
      phraseText: normalized.phraseText,
      category: normalized.category,
      locale: normalized.locale,
      sortOrder: normalized.sortOrder,
      isFavorite: normalized.isFavorite,
      isSynced: false,
    );
    _items.add(created);
    _publish();
    return created;
  }

  @override
  Future<QuickPhraseItem> update(int id, QuickPhraseDraft draft) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) {
      throw QuickPhraseNotFoundException(id);
    }

    final normalized = QuickPhraseValidation.validateAndNormalize(draft);
    final updated = _items[index].copyWith(
      label: normalized.label,
      phraseText: normalized.phraseText,
      category: normalized.category,
      locale: normalized.locale,
      sortOrder: normalized.sortOrder,
      isFavorite: normalized.isFavorite,
      isSynced: false,
    );
    _items[index] = updated;
    _publish();
    return updated;
  }

  @override
  Future<void> remove(int id) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) {
      throw QuickPhraseNotFoundException(id);
    }
    _items.removeAt(index);
    _publish();
  }

  void _publish() {
    final filtered = _activeCategory == null
        ? List<QuickPhraseItem>.of(_items)
        : _items.where((item) => item.category == _activeCategory).toList();
    filtered.sort(QuickPhraseValidation.compareItems);
    _notifier.value = List<QuickPhraseItem>.unmodifiable(filtered);
  }

  @override
  void dispose() {
    _notifier.dispose();
  }
}
