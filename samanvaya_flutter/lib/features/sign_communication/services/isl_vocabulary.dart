import 'package:flutter/foundation.dart';

/// Metadata entry for a bundled Indian Sign Language (ISL) starter gloss.
@immutable
class IslVocabularyEntry {
  const IslVocabularyEntry({
    required this.gloss,
    required this.assetPath,
    required this.durationMs,
    required this.spokenText,
    required this.triggers,
  });

  final String gloss;
  final String assetPath;
  final int durationMs;
  final String spokenText;
  final List<String> triggers;
}

/// Shared starter ISL (Indian Sign Language) vocabulary for Phase 1 mocks.
///
/// Centralizes gloss definitions so [MockTextToSignService],
/// [MockSignAvatarService], and [MockSignRecognitionService] remain consistent.
abstract final class IslVocabulary {
  static const List<IslVocabularyEntry> entries = [
    IslVocabularyEntry(
      gloss: 'NAMASTE',
      assetPath: 'assets/sign_animations/isl_namaste.glb',
      durationMs: 1400,
      spokenText: 'Namaste',
      triggers: ['namaste', 'hello', 'hi'],
    ),
    IslVocabularyEntry(
      gloss: 'THANK_YOU',
      assetPath: 'assets/sign_animations/isl_thank_you.glb',
      durationMs: 1500,
      spokenText: 'Thank you',
      triggers: ['thank you', 'thanks', 'thank'],
    ),
    IslVocabularyEntry(
      gloss: 'PLEASE',
      assetPath: 'assets/sign_animations/isl_please.glb',
      durationMs: 1300,
      spokenText: 'Please',
      triggers: ['please'],
    ),
    IslVocabularyEntry(
      gloss: 'HELP',
      assetPath: 'assets/sign_animations/isl_help.glb',
      durationMs: 1400,
      spokenText: 'I need help',
      triggers: ['help'],
    ),
    IslVocabularyEntry(
      gloss: 'YES',
      assetPath: 'assets/sign_animations/isl_yes.glb',
      durationMs: 1000,
      spokenText: 'Yes',
      triggers: ['yes', 'ok', 'okay'],
    ),
    IslVocabularyEntry(
      gloss: 'NO',
      assetPath: 'assets/sign_animations/isl_no.glb',
      durationMs: 1000,
      spokenText: 'No',
      triggers: ['no'],
    ),
    IslVocabularyEntry(
      gloss: 'SORRY',
      assetPath: 'assets/sign_animations/isl_sorry.glb',
      durationMs: 1300,
      spokenText: 'Sorry',
      triggers: ['sorry'],
    ),
    IslVocabularyEntry(
      gloss: 'WATER',
      assetPath: 'assets/sign_animations/isl_water.glb',
      durationMs: 1200,
      spokenText: 'Water please',
      triggers: ['water'],
    ),
    IslVocabularyEntry(
      gloss: 'FOOD',
      assetPath: 'assets/sign_animations/isl_food.glb',
      durationMs: 1300,
      spokenText: 'Food',
      triggers: ['food', 'eat'],
    ),
    IslVocabularyEntry(
      gloss: 'PAIN',
      assetPath: 'assets/sign_animations/isl_pain.glb',
      durationMs: 1400,
      spokenText: 'I am in pain',
      triggers: ['pain', 'hurt'],
    ),
    IslVocabularyEntry(
      gloss: 'DOCTOR',
      assetPath: 'assets/sign_animations/isl_doctor.glb',
      durationMs: 1500,
      spokenText: 'Please call a doctor',
      triggers: ['doctor'],
    ),
    IslVocabularyEntry(
      gloss: 'STOP',
      assetPath: 'assets/sign_animations/isl_stop.glb',
      durationMs: 1100,
      spokenText: 'Stop',
      triggers: ['stop'],
    ),
    IslVocabularyEntry(
      gloss: 'WAIT',
      assetPath: 'assets/sign_animations/isl_wait.glb',
      durationMs: 1200,
      spokenText: 'Please wait',
      triggers: ['wait'],
    ),
    IslVocabularyEntry(
      gloss: 'GOOD',
      assetPath: 'assets/sign_animations/isl_good.glb',
      durationMs: 1200,
      spokenText: 'Good',
      triggers: ['good', 'fine'],
    ),
    IslVocabularyEntry(
      gloss: 'HOME',
      assetPath: 'assets/sign_animations/isl_home.glb',
      durationMs: 1300,
      spokenText: 'Home',
      triggers: ['home'],
    ),
    IslVocabularyEntry(
      gloss: 'NAME',
      assetPath: 'assets/sign_animations/isl_name.glb',
      durationMs: 1300,
      spokenText: 'What is your name?',
      triggers: ['name'],
    ),
  ];

  static final List<String> glosses = List.unmodifiable(
    entries.map((entry) => entry.gloss),
  );

  static final Map<String, IslVocabularyEntry> byGloss = Map.unmodifiable({
    for (final entry in entries) entry.gloss: entry,
  });

  static final Map<String, IslVocabularyEntry> byTrigger = Map.unmodifiable({
    for (final entry in entries)
      for (final trigger in entry.triggers) trigger: entry,
  });

  /// Limited gesture subset supported by [MockSignRecognitionService].
  static const List<String> starterRecognizedGestures = [
    'NAMASTE',
    'HELP',
    'THANK_YOU',
    'YES',
    'NO',
    'WATER',
    'PAIN',
    'STOP',
  ];
}
