import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:samanvaya_client/samanvaya_client.dart' as sp;
import 'package:serverpod_auth_idp_flutter/serverpod_auth_idp_flutter.dart';

import 'local_key_value_store.dart';
import 'quick_phrase_service.dart';

/// Thin RPC gateway over `client.quickPhrase` so [ServerpodQuickPhraseService]
/// can be unit-tested deterministically without network sockets.
abstract interface class QuickPhraseGateway {
  Future<List<sp.QuickPhrase>> listMyPhrases({String? category});
  Future<sp.QuickPhrase> createPhrase(sp.QuickPhraseInput input);
  Future<sp.QuickPhrase> updatePhrase(int id, sp.QuickPhraseInput input);
  Future<void> deletePhrase(int id);
}

/// Production [QuickPhraseGateway] forwarding calls to the generated Serverpod
/// [sp.Client].
class ClientQuickPhraseGateway implements QuickPhraseGateway {
  const ClientQuickPhraseGateway(this._client);

  final sp.Client _client;

  @override
  Future<List<sp.QuickPhrase>> listMyPhrases({String? category}) =>
      _client.quickPhrase.listMyPhrases(category: category);

  @override
  Future<sp.QuickPhrase> createPhrase(sp.QuickPhraseInput input) =>
      _client.quickPhrase.createPhrase(input);

  @override
  Future<sp.QuickPhrase> updatePhrase(int id, sp.QuickPhraseInput input) =>
      _client.quickPhrase.updatePhrase(id, input);

  @override
  Future<void> deletePhrase(int id) => _client.quickPhrase.deletePhrase(id);
}

/// Serverpod-backed implementation of [QuickPhraseService] with per-user
/// isolated offline caching.
///
/// - Enforces canonical ordering (`isFavorite DESC, sortOrder ASC, id ASC`).
/// - Maps server exceptions (`QuickPhraseApi*Exception`) to existing Flutter
///   contract exceptions (`QuickPhrase*Exception`).
/// - Marks items `isSynced: true` only after the server confirms the write.
/// - Never silently falls back to mock data when server calls fail.
class ServerpodQuickPhraseService implements QuickPhraseService {
  ServerpodQuickPhraseService({
    required QuickPhraseGateway gateway,
    required LocalKeyValueStore store,
    required String? Function() authUserIdProvider,
    Listenable? authChanges,
  }) : _authUserIdProvider = authUserIdProvider,
       // ignore: prefer_initializing_formals
       _gateway = gateway,
       // ignore: prefer_initializing_formals
       _store = store,
       // ignore: prefer_initializing_formals
       _authChanges = authChanges,
       _activeUserId = _normalizeUserId(authUserIdProvider()),
       _notifier = ValueNotifier<List<QuickPhraseItem>>(const []) {
    _authChanges?.addListener(_onAuthChanged);
  }

  /// Convenience factory wiring the generated Serverpod [sp.Client] and its
  /// built-in [FlutterAuthSessionManager].
  factory ServerpodQuickPhraseService.fromClient({
    required sp.Client client,
    LocalKeyValueStore? store,
  }) {
    final auth = client.auth;
    return ServerpodQuickPhraseService(
      gateway: ClientQuickPhraseGateway(client),
      store: store ?? SharedPreferencesKeyValueStore(),
      authUserIdProvider: () => auth.authInfo?.authUserId.uuid,
      authChanges: auth.authInfoListenable,
    );
  }

  static const String guestCacheKey = 'samanvaya.quick_phrases.guest.v1';

  static String cacheKeyForUser(String? authUserId) {
    final normalized = _normalizeUserId(authUserId);
    if (normalized == null) {
      return guestCacheKey;
    }
    return 'samanvaya.quick_phrases.user.$normalized.v1';
  }

  static QuickPhraseItem itemFromModel(
    sp.QuickPhrase model, {
    required bool isSynced,
  }) {
    final id = model.id;
    if (id == null) {
      throw StateError('Server QuickPhrase row is missing its id.');
    }
    return QuickPhraseItem(
      id: id,
      label: model.label,
      phraseText: model.phraseText,
      category: model.category,
      locale: model.locale,
      sortOrder: model.sortOrder,
      isFavorite: model.isFavorite,
      isSynced: isSynced,
    );
  }

  static sp.QuickPhraseInput inputFromDraft(QuickPhraseDraft draft) {
    final normalized = QuickPhraseValidation.validateAndNormalize(draft);
    return sp.QuickPhraseInput(
      label: normalized.label,
      phraseText: normalized.phraseText,
      category: normalized.category,
      locale: normalized.locale,
      sortOrder: normalized.sortOrder,
      isFavorite: normalized.isFavorite,
    );
  }

  final QuickPhraseGateway _gateway;
  final LocalKeyValueStore _store;
  final String? Function() _authUserIdProvider;
  final Listenable? _authChanges;
  final ValueNotifier<List<QuickPhraseItem>> _notifier;

  final List<QuickPhraseItem> _items = <QuickPhraseItem>[];
  String? _activeUserId;
  String? _activeCategory;
  int _sessionEpoch = 0;
  bool _disposed = false;

  @override
  ValueListenable<List<QuickPhraseItem>> get phrases => _notifier;

  @override
  Future<void> load({String? category}) async {
    if (_disposed) return;
    _syncActiveUserIfNeeded();
    final epoch = _sessionEpoch;
    final userId = _activeUserId;
    final normalizedCategory = _normalizeCategory(category);
    _activeCategory = normalizedCategory;

    await _loadCacheIntoItems(userId: userId, epoch: epoch);
    if (_disposed || epoch != _sessionEpoch) return;
    _publish();

    if (userId == null) {
      return;
    }

    final remoteRows = await _gateway.listMyPhrases(
      category: normalizedCategory,
    );
    if (_disposed || epoch != _sessionEpoch) return;

    final fetchedItems = remoteRows
        .map((row) => itemFromModel(row, isSynced: true))
        .toList();

    if (normalizedCategory == null) {
      _items
        ..clear()
        ..addAll(fetchedItems);
    } else {
      _items.removeWhere((item) => item.category == normalizedCategory);
      _items.addAll(fetchedItems);
    }

    await _persistCache(userId: userId);
    if (_disposed || epoch != _sessionEpoch) return;
    _publish();
  }

  @override
  Future<QuickPhraseItem> add(QuickPhraseDraft draft) async {
    if (_disposed) {
      throw StateError('QuickPhraseService has been disposed.');
    }
    _syncActiveUserIfNeeded();
    final epoch = _sessionEpoch;
    final userId = _activeUserId;
    final normalized = QuickPhraseValidation.validateAndNormalize(draft);

    if (userId == null) {
      if (_items.length >= QuickPhraseValidation.maxPhrasesPerUser) {
        throw const QuickPhraseLimitException(
          QuickPhraseValidation.maxPhrasesPerUser,
        );
      }
      final nextId = _items.isEmpty
          ? 1
          : _items.map((item) => item.id).reduce((a, b) => a > b ? a : b) + 1;
      final created = QuickPhraseItem(
        id: nextId,
        label: normalized.label,
        phraseText: normalized.phraseText,
        category: normalized.category,
        locale: normalized.locale,
        sortOrder: normalized.sortOrder,
        isFavorite: normalized.isFavorite,
        isSynced: false,
      );
      _items.add(created);
      await _persistCache(userId: null);
      if (!_disposed && epoch == _sessionEpoch) {
        _publish();
      }
      return created;
    }

    try {
      final serverRow = await _gateway.createPhrase(inputFromDraft(normalized));
      final created = itemFromModel(serverRow, isSynced: true);
      if (_disposed || epoch != _sessionEpoch) {
        return created;
      }
      _items.removeWhere((item) => item.id == created.id);
      _items.add(created);
      await _persistCache(userId: userId);
      if (!_disposed && epoch == _sessionEpoch) {
        _publish();
      }
      return created;
    } on sp.QuickPhraseApiValidationException catch (error) {
      throw QuickPhraseValidationException(
        field: error.field,
        message: error.message,
      );
    } on sp.QuickPhraseApiLimitException catch (error) {
      throw QuickPhraseLimitException(error.maxCount);
    }
  }

  @override
  Future<QuickPhraseItem> update(int id, QuickPhraseDraft draft) async {
    if (_disposed) {
      throw StateError('QuickPhraseService has been disposed.');
    }
    _syncActiveUserIfNeeded();
    final epoch = _sessionEpoch;
    final userId = _activeUserId;
    final normalized = QuickPhraseValidation.validateAndNormalize(draft);

    if (userId == null) {
      final index = _items.indexWhere((item) => item.id == id);
      if (index == -1) {
        throw QuickPhraseNotFoundException(id);
      }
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
      await _persistCache(userId: null);
      if (!_disposed && epoch == _sessionEpoch) {
        _publish();
      }
      return updated;
    }

    try {
      final serverRow = await _gateway.updatePhrase(
        id,
        inputFromDraft(normalized),
      );
      final updated = itemFromModel(serverRow, isSynced: true);
      if (_disposed || epoch != _sessionEpoch) {
        return updated;
      }
      final index = _items.indexWhere((item) => item.id == updated.id);
      if (index == -1) {
        _items.add(updated);
      } else {
        _items[index] = updated;
      }
      await _persistCache(userId: userId);
      if (!_disposed && epoch == _sessionEpoch) {
        _publish();
      }
      return updated;
    } on sp.QuickPhraseApiValidationException catch (error) {
      throw QuickPhraseValidationException(
        field: error.field,
        message: error.message,
      );
    } on sp.QuickPhraseApiNotFoundException catch (error) {
      throw QuickPhraseNotFoundException(error.id);
    }
  }

  @override
  Future<void> remove(int id) async {
    if (_disposed) {
      throw StateError('QuickPhraseService has been disposed.');
    }
    _syncActiveUserIfNeeded();
    final epoch = _sessionEpoch;
    final userId = _activeUserId;

    if (userId == null) {
      final index = _items.indexWhere((item) => item.id == id);
      if (index == -1) {
        throw QuickPhraseNotFoundException(id);
      }
      _items.removeAt(index);
      await _persistCache(userId: null);
      if (!_disposed && epoch == _sessionEpoch) {
        _publish();
      }
      return;
    }

    try {
      await _gateway.deletePhrase(id);
      if (_disposed || epoch != _sessionEpoch) {
        return;
      }
      _items.removeWhere((item) => item.id == id);
      await _persistCache(userId: userId);
      if (!_disposed && epoch == _sessionEpoch) {
        _publish();
      }
    } on sp.QuickPhraseApiNotFoundException catch (error) {
      throw QuickPhraseNotFoundException(error.id);
    }
  }

  void _onAuthChanged() {
    if (_disposed) return;
    final nextUserId = _normalizeUserId(_authUserIdProvider());
    if (nextUserId == _activeUserId) {
      return;
    }
    _sessionEpoch++;
    final epoch = _sessionEpoch;
    _activeUserId = nextUserId;
    _items.clear();
    _publish();

    unawaited(_refreshAfterAuthChange(userId: nextUserId, epoch: epoch));
  }

  void _syncActiveUserIfNeeded() {
    final nextUserId = _normalizeUserId(_authUserIdProvider());
    if (nextUserId != _activeUserId) {
      _sessionEpoch++;
      _activeUserId = nextUserId;
      _items.clear();
      _publish();
    }
  }

  Future<void> _refreshAfterAuthChange({
    required String? userId,
    required int epoch,
  }) async {
    await _loadCacheIntoItems(userId: userId, epoch: epoch);
    if (_disposed || epoch != _sessionEpoch) return;
    _publish();

    if (userId == null) return;
    try {
      final remoteRows = await _gateway.listMyPhrases(
        category: _activeCategory,
      );
      if (_disposed || epoch != _sessionEpoch) return;
      final fetchedItems = remoteRows
          .map((row) => itemFromModel(row, isSynced: true))
          .toList();
      if (_activeCategory == null) {
        _items
          ..clear()
          ..addAll(fetchedItems);
      } else {
        _items.removeWhere((item) => item.category == _activeCategory);
        _items.addAll(fetchedItems);
      }
      await _persistCache(userId: userId);
      if (!_disposed && epoch == _sessionEpoch) {
        _publish();
      }
    } catch (_) {
      // Keep cached phrases for this user on background auth-refresh failure;
      // direct calls to load()/add()/update()/remove() still surface errors.
    }
  }

  Future<void> _loadCacheIntoItems({
    required String? userId,
    required int epoch,
  }) async {
    final raw = await _store.readString(cacheKeyForUser(userId));
    if (_disposed || epoch != _sessionEpoch) return;

    _items.clear();
    if (raw == null || raw.isEmpty) {
      return;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List<dynamic>) {
        return;
      }
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          _items.add(_decodeItem(entry));
        }
      }
    } catch (_) {
      _items.clear();
    }
  }

  Future<void> _persistCache({required String? userId}) async {
    final sorted = List<QuickPhraseItem>.of(_items)
      ..sort(QuickPhraseValidation.compareItems);
    final payload = sorted.map(_encodeItem).toList();
    await _store.writeString(cacheKeyForUser(userId), jsonEncode(payload));
  }

  void _publish() {
    if (_disposed) return;
    final filtered = _activeCategory == null
        ? List<QuickPhraseItem>.of(_items)
        : _items.where((item) => item.category == _activeCategory).toList();
    filtered.sort(QuickPhraseValidation.compareItems);
    _notifier.value = List<QuickPhraseItem>.unmodifiable(filtered);
  }

  static Map<String, dynamic> _encodeItem(QuickPhraseItem item) {
    return <String, dynamic>{
      'id': item.id,
      'label': item.label,
      'phraseText': item.phraseText,
      'category': item.category,
      'locale': item.locale,
      'sortOrder': item.sortOrder,
      'isFavorite': item.isFavorite,
      'isSynced': item.isSynced,
    };
  }

  static QuickPhraseItem _decodeItem(Map<String, dynamic> json) {
    return QuickPhraseItem(
      id: json['id'] as int,
      label: json['label'] as String,
      phraseText: json['phraseText'] as String,
      category: (json['category'] as String?) ?? 'general',
      locale: (json['locale'] as String?) ?? 'en',
      sortOrder: (json['sortOrder'] as int?) ?? 0,
      isFavorite: (json['isFavorite'] as bool?) ?? false,
      isSynced: (json['isSynced'] as bool?) ?? false,
    );
  }

  static String? _normalizeCategory(String? category) {
    final trimmed = category?.trim().toLowerCase();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static String? _normalizeUserId(String? userId) {
    final trimmed = userId?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _authChanges?.removeListener(_onAuthChanged);
    _notifier.dispose();
  }
}
