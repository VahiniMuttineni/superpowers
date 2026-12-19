import 'package:flutter/foundation.dart';

import '../../../core/services/preferences_service.dart';
import '../../../core/services/quick_phrase_service.dart';
import '../../../core/services/speech_coordinator.dart';
import '../models/accessibility_feature_state.dart';
import '../services/aac_speech_service.dart';

/// Controller for Member 4's AAC Quick Phrases Board (`/accessibility/aac`).
///
/// Consumes Member 1's shared [QuickPhraseService] (integer IDs) and
/// [PreferencesService] (for voice locale fallback only).
///
/// Explicit AAC speech requests ALWAYS invoke [AacSpeechService.speak] even
/// when `PreferencesService.audioAlertsEnabled` is `false`.
class QuickPhrasesController extends ChangeNotifier {
  QuickPhrasesController({
    required this._quickPhraseService,
    required this._preferencesService,
    required this._speechService,
  }) {
    _quickPhraseService.phrases.addListener(_onPhrasesChanged);
    _speechService.status.addListener(_onSpeechStatusChanged);
  }

  final QuickPhraseService _quickPhraseService;
  final PreferencesService _preferencesService;
  final AacSpeechService _speechService;

  static const List<String> defaultCategories = <String>[
    'needs',
    'greetings',
    'urgent',
    'general',
  ];

  AccessibilityFeatureState<List<QuickPhraseItem>> _state =
      const AccessibilityFeatureState<List<QuickPhraseItem>>.loading();
  String? _selectedCategory;
  int? _speakingPhraseId;
  String? _lastSpokenLabel;
  String? _speechNotice;
  int _loadGeneration = 0;
  bool _disposed = false;

  AccessibilityFeatureState<List<QuickPhraseItem>> get state => _state;
  List<QuickPhraseItem> get phrases => _state.data ?? const <QuickPhraseItem>[];
  String? get selectedCategory => _selectedCategory;
  int? get speakingPhraseId => _speakingPhraseId;
  String? get lastSpokenLabel => _lastSpokenLabel;
  AacSpeechStatus get speechStatus => _speechService.status.value;
  String? get speechNotice => _speechNotice;

  /// Effective BCP-47 voice locale (prefers explicit `voiceLocale`).
  String get effectiveVoiceLocale {
    final prefs = _preferencesService.state.value.current;
    final voice = prefs.voiceLocale?.trim();
    if (voice != null && voice.isNotEmpty) {
      return voice;
    }
    return prefs.preferredLanguage.trim().isEmpty
        ? 'en'
        : prefs.preferredLanguage.trim();
  }

  /// Categories displayed as filter pills on the board.
  List<String> get availableCategories {
    final ordered = <String>[...defaultCategories];
    for (final item in phrases) {
      if (!ordered.contains(item.category)) {
        ordered.add(item.category);
      }
    }
    return ordered;
  }

  /// Loads quick phrases from the shared [QuickPhraseService].
  ///
  /// Set [clearData] to `true` on authentication transitions so previous
  /// account or guest phrases are removed immediately and cannot remain visible
  /// during loading or if the reload fails.
  Future<void> load({String? category, bool clearData = false}) async {
    final generation = ++_loadGeneration;
    final normalized = _normalizeCategory(category);
    _selectedCategory = normalized;
    if (clearData) {
      _speakingPhraseId = null;
      _lastSpokenLabel = null;
      _speechNotice = null;
    }
    _emit(
      AccessibilityFeatureState<List<QuickPhraseItem>>.loading(
        data: clearData ? null : _state.data,
      ),
    );

    try {
      await _quickPhraseService.load(category: normalized);
      if (_disposed || generation != _loadGeneration) {
        return;
      }
      _emit(
        AccessibilityFeatureState<List<QuickPhraseItem>>.success(
          List<QuickPhraseItem>.unmodifiable(
            _quickPhraseService.phrases.value,
          ),
        ),
      );
    } catch (_) {
      if (_disposed || generation != _loadGeneration) {
        return;
      }
      _emit(
        AccessibilityFeatureState<List<QuickPhraseItem>>.error(
          'Could not load quick phrases. Please retry.',
          data: clearData ? null : _state.data,
        ),
      );
    }
  }

  /// Filters the board by [category] (`null` shows all categories).
  Future<void> selectCategory(String? category) => load(category: category);

  /// Adds a new quick phrase via [QuickPhraseService].
  Future<bool> addPhrase(QuickPhraseDraft draft) =>
      _runMutation(() => _quickPhraseService.add(draft));

  /// Updates an existing quick phrase identified by integer [id].
  Future<bool> updatePhrase(int id, QuickPhraseDraft draft) =>
      _runMutation(() => _quickPhraseService.update(id, draft));

  /// Toggles favorite status for [item] using its integer ID.
  Future<bool> toggleFavorite(QuickPhraseItem item) {
    return updatePhrase(
      item.id,
      QuickPhraseDraft(
        label: item.label,
        phraseText: item.phraseText,
        category: item.category,
        locale: item.locale,
        sortOrder: item.sortOrder,
        isFavorite: !item.isFavorite,
      ),
    );
  }

  /// Removes the quick phrase identified by integer [id].
  Future<bool> deletePhrase(int id) async {
    final ok = await _runMutation(() => _quickPhraseService.remove(id));
    if (ok && _speakingPhraseId == id) {
      await stopSpeech();
    }
    return ok;
  }

  /// Explicitly speaks [item] through [AacSpeechService].
  ///
  /// Intentionally bypasses `PreferencesService.audioAlertsEnabled` so AAC
  /// communication remains usable even when passive audio alerts are muted.
  Future<void> speakPhrase(QuickPhraseItem item) async {
    if (_disposed) {
      return;
    }
    final prefs = _preferencesService.state.value.current;
    final preferredVoice = prefs.voiceLocale?.trim();
    final locale = (preferredVoice != null && preferredVoice.isNotEmpty)
        ? preferredVoice
        : (item.locale.trim().isNotEmpty
              ? item.locale.trim()
              : effectiveVoiceLocale);

    _speakingPhraseId = item.id;
    _lastSpokenLabel = item.label;
    _speechNotice = null;
    _safeNotify();

    await _speechService.speak(item.phraseText, locale: locale);
    if (_disposed) {
      return;
    }

    final outcome = _speechService is CoordinatorAacSpeechService
        ? _speechService.lastOutcome
        : null;

    if (outcome != null) {
      _speechNotice = switch (outcome) {
        SpeechOutcome.unavailable =>
          'Speech output is unavailable on this device. Phrase text is still shown for visual communication.',
        SpeechOutcome.skippedBusy =>
          'Another higher-priority speech message is currently active.',
        SpeechOutcome.skippedInactiveModule =>
          'Speech was skipped because another module is currently active.',
        SpeechOutcome.cancelled =>
          'Speech playback was stopped or replaced by another request.',
        SpeechOutcome.completed || SpeechOutcome.skippedEmpty => null,
      };
      if (outcome != SpeechOutcome.completed) {
        _speakingPhraseId = null;
      }
    } else {
      _speechNotice = switch (_speechService.status.value) {
        AacSpeechStatus.unavailable =>
          'Speech output is unavailable on this device. Phrase text is still shown for visual communication.',
        AacSpeechStatus.error =>
          'Could not play speech output right now. Try again or show the phrase card.',
        AacSpeechStatus.speaking || AacSpeechStatus.idle => null,
      };
    }
    _safeNotify();
  }

  /// Stops active speech output immediately.
  Future<void> stopSpeech() async {
    await _speechService.stop();
    if (_disposed) {
      return;
    }
    _speakingPhraseId = null;
    _safeNotify();
  }

  Future<bool> _runMutation(Future<Object?> Function() action) async {
    if (_disposed) {
      return false;
    }
    final generation = _loadGeneration;
    _emit(
      _state.copyWith(
        isSubmitting: true,
        clearErrorMessage: true,
        clearUnavailableMessage: true,
      ),
    );

    try {
      await action();
      if (_disposed || generation != _loadGeneration) {
        return false;
      }
      _emit(
        AccessibilityFeatureState<List<QuickPhraseItem>>.success(
          List<QuickPhraseItem>.unmodifiable(
            _quickPhraseService.phrases.value,
          ),
        ),
      );
      return true;
    } on QuickPhraseValidationException catch (e) {
      if (_disposed || generation != _loadGeneration) {
        return false;
      }
      _emitError(e.message);
      return false;
    } on QuickPhraseNotFoundException catch (e) {
      if (_disposed || generation != _loadGeneration) {
        return false;
      }
      _emitError('Phrase #${e.id} was not found.');
      return false;
    } on QuickPhraseLimitException catch (e) {
      if (_disposed || generation != _loadGeneration) {
        return false;
      }
      _emitError(
        'Limit reached: you can save up to ${e.maxCount} quick phrases.',
      );
      return false;
    } catch (_) {
      if (_disposed || generation != _loadGeneration) {
        return false;
      }
      _emitError('Could not save your quick phrase changes. Please retry.');
      return false;
    }
  }

  String? _normalizeCategory(String? category) {
    final trimmed = category?.trim().toLowerCase();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  void _onPhrasesChanged() {
    if (_disposed || _state.isLoading) {
      return;
    }
    if (_state.isSuccess) {
      _emit(
        AccessibilityFeatureState<List<QuickPhraseItem>>.success(
          List<QuickPhraseItem>.unmodifiable(
            _quickPhraseService.phrases.value,
          ),
        ),
      );
    }
  }

  void _onSpeechStatusChanged() {
    if (_disposed) {
      return;
    }
    if (_speechService.status.value != AacSpeechStatus.speaking &&
        _speechService.status.value != AacSpeechStatus.error &&
        _speechService.status.value != AacSpeechStatus.unavailable) {
      _speakingPhraseId = null;
    }
    _safeNotify();
  }

  void _emitError(String message) {
    _emit(
      AccessibilityFeatureState<List<QuickPhraseItem>>.error(
        message,
        data: _state.data,
      ),
    );
  }

  void _emit(AccessibilityFeatureState<List<QuickPhraseItem>> next) {
    _state = next;
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _quickPhraseService.phrases.removeListener(_onPhrasesChanged);
    _speechService.status.removeListener(_onSpeechStatusChanged);
    super.dispose();
  }
}
