import 'package:flutter/foundation.dart';

/// Shared validation rules for [UserPreferencesDraft] matching
/// `docs/database_contracts.md`.
abstract final class PreferencesValidation {
  static const int maxLocaleLength = 16;
  static const double minTextScale = 0.8;
  static const double maxTextScale = 2.0;

  static final RegExp _bcp47Pattern = RegExp(
    r'^[a-zA-Z]{2,3}(-[a-zA-Z0-9]{2,8})*$',
  );

  /// Validates and normalizes a [UserPreferencesDraft].
  ///
  /// Throws [PreferencesValidationException] if any field violates contract
  /// rules.
  static UserPreferencesDraft validateAndNormalize(UserPreferencesDraft draft) {
    final normalizedLanguage = draft.preferredLanguage.trim();
    if (normalizedLanguage.isEmpty ||
        normalizedLanguage.length > maxLocaleLength ||
        !_bcp47Pattern.hasMatch(normalizedLanguage)) {
      throw const PreferencesValidationException(
        field: 'preferredLanguage',
        message: 'Must be a non-empty BCP-47 language tag (max 16 chars).',
      );
    }

    String? normalizedVoiceLocale;
    final rawVoiceLocale = draft.voiceLocale;
    if (rawVoiceLocale != null) {
      final trimmed = rawVoiceLocale.trim();
      if (trimmed.isNotEmpty) {
        if (trimmed.length > maxLocaleLength ||
            !_bcp47Pattern.hasMatch(trimmed)) {
          throw const PreferencesValidationException(
            field: 'voiceLocale',
            message: 'Must be a valid BCP-47 language tag (max 16 chars).',
          );
        }
        normalizedVoiceLocale = trimmed;
      }
    }

    if (draft.textScale.isNaN ||
        draft.textScale.isInfinite ||
        draft.textScale < minTextScale ||
        draft.textScale > maxTextScale) {
      throw const PreferencesValidationException(
        field: 'textScale',
        message: 'Must be a finite number between 0.8 and 2.0.',
      );
    }

    return draft.copyWith(
      preferredLanguage: normalizedLanguage,
      voiceLocale: normalizedVoiceLocale,
      clearVoiceLocale: normalizedVoiceLocale == null,
    );
  }
}

/// Exception thrown when preference values violate contract constraints.
class PreferencesValidationException implements Exception {
  const PreferencesValidationException({
    required this.field,
    required this.message,
  });

  final String field;
  final String message;

  @override
  String toString() => 'PreferencesValidationException($field): $message';
}

/// Editable accessibility, sensory-friendly, language, and alert preferences.
///
/// Mirrors the editable fields of the planned Serverpod `UserPreferences`
/// model without exposing server-owned identifiers or timestamps.
@immutable
class UserPreferencesDraft {
  const UserPreferencesDraft({
    this.preferredLanguage = 'en',
    this.voiceLocale,
    this.textScale = 1.0,
    this.highContrast = false,
    this.reduceMotion = false,
    this.sensoryFriendlyMode = false,
    this.simplifiedLayout = false,
    this.captionsEnabled = true,
    this.audioAlertsEnabled = true,
    this.hapticAlertsEnabled = true,
    this.visualAlertsEnabled = true,
  });

  final String preferredLanguage;
  final String? voiceLocale;
  final double textScale;
  final bool highContrast;
  final bool reduceMotion;
  final bool sensoryFriendlyMode;
  final bool simplifiedLayout;
  final bool captionsEnabled;
  final bool audioAlertsEnabled;
  final bool hapticAlertsEnabled;
  final bool visualAlertsEnabled;

  /// Returns `true` when all three alert delivery channels are disabled.
  bool get allAlertsDisabled =>
      !audioAlertsEnabled && !hapticAlertsEnabled && !visualAlertsEnabled;

  UserPreferencesDraft copyWith({
    String? preferredLanguage,
    String? voiceLocale,
    bool clearVoiceLocale = false,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
  }) {
    return UserPreferencesDraft(
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      voiceLocale: clearVoiceLocale ? null : (voiceLocale ?? this.voiceLocale),
      textScale: textScale ?? this.textScale,
      highContrast: highContrast ?? this.highContrast,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      sensoryFriendlyMode: sensoryFriendlyMode ?? this.sensoryFriendlyMode,
      simplifiedLayout: simplifiedLayout ?? this.simplifiedLayout,
      captionsEnabled: captionsEnabled ?? this.captionsEnabled,
      audioAlertsEnabled: audioAlertsEnabled ?? this.audioAlertsEnabled,
      hapticAlertsEnabled: hapticAlertsEnabled ?? this.hapticAlertsEnabled,
      visualAlertsEnabled: visualAlertsEnabled ?? this.visualAlertsEnabled,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UserPreferencesDraft &&
            preferredLanguage == other.preferredLanguage &&
            voiceLocale == other.voiceLocale &&
            textScale == other.textScale &&
            highContrast == other.highContrast &&
            reduceMotion == other.reduceMotion &&
            sensoryFriendlyMode == other.sensoryFriendlyMode &&
            simplifiedLayout == other.simplifiedLayout &&
            captionsEnabled == other.captionsEnabled &&
            audioAlertsEnabled == other.audioAlertsEnabled &&
            hapticAlertsEnabled == other.hapticAlertsEnabled &&
            visualAlertsEnabled == other.visualAlertsEnabled;
  }

  @override
  int get hashCode => Object.hash(
    preferredLanguage,
    voiceLocale,
    textScale,
    highContrast,
    reduceMotion,
    sensoryFriendlyMode,
    simplifiedLayout,
    captionsEnabled,
    audioAlertsEnabled,
    hapticAlertsEnabled,
    visualAlertsEnabled,
  );
}

/// Client snapshot of user preferences including server-authoritative metadata.
///
/// Used until the generated `samanvaya_client` `UserPreferences` model is added
/// in Stage 5.
@immutable
class UserPreferencesSnapshot {
  const UserPreferencesSnapshot({
    required this.values,
    required this.version,
    required this.updatedAt,
    this.createdAt,
  });

  final UserPreferencesDraft values;
  final int version;
  final DateTime updatedAt;
  final DateTime? createdAt;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UserPreferencesSnapshot &&
            values == other.values &&
            version == other.version &&
            updatedAt == other.updatedAt &&
            createdAt == other.createdAt;
  }

  @override
  int get hashCode => Object.hash(values, version, updatedAt, createdAt);
}

/// Observable state exposed by [PreferencesService].
@immutable
class PreferencesState {
  const PreferencesState({
    required this.current,
    this.baseServerVersion,
    this.isDirty = false,
    this.isSyncing = false,
    this.conflictServerCopy,
    this.errorMessage,
  });

  final UserPreferencesDraft current;
  final int? baseServerVersion;
  final bool isDirty;
  final bool isSyncing;
  final UserPreferencesSnapshot? conflictServerCopy;
  final String? errorMessage;

  bool get hasConflict => conflictServerCopy != null;

  PreferencesState copyWith({
    UserPreferencesDraft? current,
    int? baseServerVersion,
    bool clearBaseServerVersion = false,
    bool? isDirty,
    bool? isSyncing,
    UserPreferencesSnapshot? conflictServerCopy,
    bool clearConflict = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PreferencesState(
      current: current ?? this.current,
      baseServerVersion: clearBaseServerVersion
          ? null
          : (baseServerVersion ?? this.baseServerVersion),
      isDirty: isDirty ?? this.isDirty,
      isSyncing: isSyncing ?? this.isSyncing,
      conflictServerCopy: clearConflict
          ? null
          : (conflictServerCopy ?? this.conflictServerCopy),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Offline-first contract for reading, editing, and syncing accessibility,
/// sensory-friendly, language, and alert preferences.
abstract interface class PreferencesService {
  ValueListenable<PreferencesState> get state;

  /// Loads cached preferences immediately (and triggers sync if applicable).
  Future<void> load();

  /// Validates and persists [draft] locally, marking state dirty until synced.
  Future<void> update(UserPreferencesDraft draft);

  /// Resolves an active optimistic-concurrency conflict.
  ///
  /// When [keepLocal] is `true`, unsynced local edits overwrite the latest
  /// server copy with an incremented version. When `false`, the server copy
  /// replaces local state.
  Future<void> resolveConflict({required bool keepLocal});

  /// Resets editable preferences back to accessible defaults.
  Future<void> resetToDefaults();

  /// Reconciles local preferences with the backend using optimistic
  /// concurrency (`baseServerVersion` vs server `version`).
  Future<void> syncWithServer();

  /// Returns `true` if applying [draft] disables audio, haptic, and visual
  /// alerts simultaneously so UI can warn the user first.
  bool wouldDisableAllAlerts(UserPreferencesDraft draft);

  /// Releases resources owned by this service.
  void dispose();
}
