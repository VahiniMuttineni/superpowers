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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// Editable accessibility, sensory-friendly, language, and alert preferences.
abstract class UserPreferencesInput
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  UserPreferencesInput._({
    String? preferredLanguage,
    this.voiceLocale,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
  }) : preferredLanguage = preferredLanguage ?? 'en',
       textScale = textScale ?? 1.0,
       highContrast = highContrast ?? false,
       reduceMotion = reduceMotion ?? false,
       sensoryFriendlyMode = sensoryFriendlyMode ?? false,
       simplifiedLayout = simplifiedLayout ?? false,
       captionsEnabled = captionsEnabled ?? true,
       audioAlertsEnabled = audioAlertsEnabled ?? true,
       hapticAlertsEnabled = hapticAlertsEnabled ?? true,
       visualAlertsEnabled = visualAlertsEnabled ?? true;

  factory UserPreferencesInput({
    String? preferredLanguage,
    String? voiceLocale,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
  }) = _UserPreferencesInputImpl;

  factory UserPreferencesInput.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return UserPreferencesInput(
      preferredLanguage: jsonSerialization['preferredLanguage'] as String?,
      voiceLocale: jsonSerialization['voiceLocale'] as String?,
      textScale: (jsonSerialization['textScale'] as num?)?.toDouble(),
      highContrast: jsonSerialization['highContrast'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['highContrast']),
      reduceMotion: jsonSerialization['reduceMotion'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['reduceMotion']),
      sensoryFriendlyMode: jsonSerialization['sensoryFriendlyMode'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['sensoryFriendlyMode'],
            ),
      simplifiedLayout: jsonSerialization['simplifiedLayout'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['simplifiedLayout'],
            ),
      captionsEnabled: jsonSerialization['captionsEnabled'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['captionsEnabled'],
            ),
      audioAlertsEnabled: jsonSerialization['audioAlertsEnabled'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['audioAlertsEnabled'],
            ),
      hapticAlertsEnabled: jsonSerialization['hapticAlertsEnabled'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['hapticAlertsEnabled'],
            ),
      visualAlertsEnabled: jsonSerialization['visualAlertsEnabled'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(
              jsonSerialization['visualAlertsEnabled'],
            ),
    );
  }

  /// Preferred UI and content language (BCP-47 tag, e.g. 'en').
  String preferredLanguage;

  /// Optional speech/voice locale (BCP-47 tag); blank normalizes to null.
  String? voiceLocale;

  /// Relative text scaling multiplier (validated server-side to 0.8 - 2.0).
  double textScale;

  /// Enables high-contrast visual theme.
  bool highContrast;

  /// Reduces non-essential animations and transitions.
  bool reduceMotion;

  /// Enables calmer, lower-stimulation UI defaults.
  bool sensoryFriendlyMode;

  /// Reduces visual clutter with simplified layout spacing.
  bool simplifiedLayout;

  /// Enables captions/subtitles where supported.
  bool captionsEnabled;

  /// Enables spoken or audio alert cues.
  bool audioAlertsEnabled;

  /// Enables haptic/vibration alert cues.
  bool hapticAlertsEnabled;

  /// Enables visual banner/flash alert cues.
  bool visualAlertsEnabled;

  /// Returns a shallow copy of this [UserPreferencesInput]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  UserPreferencesInput copyWith({
    String? preferredLanguage,
    String? voiceLocale,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'UserPreferencesInput',
      'preferredLanguage': preferredLanguage,
      if (voiceLocale != null) 'voiceLocale': voiceLocale,
      'textScale': textScale,
      'highContrast': highContrast,
      'reduceMotion': reduceMotion,
      'sensoryFriendlyMode': sensoryFriendlyMode,
      'simplifiedLayout': simplifiedLayout,
      'captionsEnabled': captionsEnabled,
      'audioAlertsEnabled': audioAlertsEnabled,
      'hapticAlertsEnabled': hapticAlertsEnabled,
      'visualAlertsEnabled': visualAlertsEnabled,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'UserPreferencesInput',
      'preferredLanguage': preferredLanguage,
      if (voiceLocale != null) 'voiceLocale': voiceLocale,
      'textScale': textScale,
      'highContrast': highContrast,
      'reduceMotion': reduceMotion,
      'sensoryFriendlyMode': sensoryFriendlyMode,
      'simplifiedLayout': simplifiedLayout,
      'captionsEnabled': captionsEnabled,
      'audioAlertsEnabled': audioAlertsEnabled,
      'hapticAlertsEnabled': hapticAlertsEnabled,
      'visualAlertsEnabled': visualAlertsEnabled,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UserPreferencesInputImpl extends UserPreferencesInput {
  _UserPreferencesInputImpl({
    String? preferredLanguage,
    String? voiceLocale,
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? sensoryFriendlyMode,
    bool? simplifiedLayout,
    bool? captionsEnabled,
    bool? audioAlertsEnabled,
    bool? hapticAlertsEnabled,
    bool? visualAlertsEnabled,
  }) : super._(
         preferredLanguage: preferredLanguage,
         voiceLocale: voiceLocale,
         textScale: textScale,
         highContrast: highContrast,
         reduceMotion: reduceMotion,
         sensoryFriendlyMode: sensoryFriendlyMode,
         simplifiedLayout: simplifiedLayout,
         captionsEnabled: captionsEnabled,
         audioAlertsEnabled: audioAlertsEnabled,
         hapticAlertsEnabled: hapticAlertsEnabled,
         visualAlertsEnabled: visualAlertsEnabled,
       );

  /// Returns a shallow copy of this [UserPreferencesInput]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  UserPreferencesInput copyWith({
    String? preferredLanguage,
    Object? voiceLocale = _Undefined,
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
    return UserPreferencesInput(
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      voiceLocale: voiceLocale is String? ? voiceLocale : this.voiceLocale,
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
}
