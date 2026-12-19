import 'package:flutter/foundation.dart';

import 'sign_token.dart';

/// Standardized categories for SAMANVAYA's expandable Indian Sign Language
/// (ISL) gesture library.
enum IslGestureCategory {
  alphabet(
    id: 'alphabet',
    label: 'ISL Alphabet (A–Z)',
    description: 'Manual letter shapes used only for fingerspelling fallback.',
  ),
  numbers(
    id: 'numbers',
    label: 'Numbers (0–9)',
    description: 'Numeric handshapes for quantities, dates, and phone numbers.',
  ),
  greetings(
    id: 'greetings',
    label: 'Greetings & Introductions',
    description: 'Opening greetings, polite acknowledgements, and names.',
  ),
  people(
    id: 'people',
    label: 'People & Relationships',
    description: 'Pronouns, family members, helpers, and community roles.',
  ),
  everyday(
    id: 'everyday',
    label: 'Everyday Communication',
    description: 'High-frequency responses, questions, time, and actions.',
  ),
  foodAndDrink(
    id: 'food_and_drink',
    label: 'Food & Drink',
    description: 'Meals, hydration, dietary needs, and requests.',
  ),
  healthMedical(
    id: 'health_medical',
    label: 'Health & Medical Communication',
    description: 'Symptoms, care needs, appointments, and clinic terms.',
  ),
  travelDirections(
    id: 'travel_directions',
    label: 'Travel & Directions',
    description: 'Wayfinding, transit stops, movement, and locations.',
  ),
  education(
    id: 'education',
    label: 'Education & Learning',
    description: 'Classroom terms, instructions, reading, and study concepts.',
  ),
  emergency(
    id: 'emergency',
    label: 'Emergency Communication',
    description: 'Urgent assistance, safety alerts, and stop/wait warnings.',
  ),
  commonPhrases(
    id: 'common_phrases',
    label: 'Common Validated Phrases',
    description: 'Reviewed multi-word ISL expressions and non-manual cues.',
  );

  const IslGestureCategory({
    required this.id,
    required this.label,
    required this.description,
  });

  final String id;
  final String label;
  final String description;
}

/// Axis 1 — Whether English input mapped to a vocabulary gloss.
enum IslMappingStatus {
  mappedToGloss('Mapped Gloss'),
  synonymMapped('Synonym Match (Mock Only)'),
  fingerspellingFallback('Fingerspelling Fallback'),
  unmapped('Unmapped');

  const IslMappingStatus(this.label);

  final String label;
}

/// Axis 2 — Whether a loadable, licensed animation clip actually exists for
/// the CC0 humanoid rig.
enum AnimationAssetStatus {
  availableAndLoadable('Asset Loadable'),
  missingAsset('Missing Asset'),
  excludedPendingLicense('Excluded (License Pending)'),
  proceduralDemoOnly('Demo Pose Only');

  const AnimationAssetStatus(this.label);

  final String label;
}

/// Axis 3 — Whether a fluent ISL signer has independently verified that the
/// animation correctly communicates the intended ISL sign.
enum IslValidationStatus {
  signerValidated('Signer Validated'),
  pendingReview('Pending Signer Review'),
  notIslDemo('Not ISL (Demo)'),
  unvalidated('Unvalidated');

  const IslValidationStatus(this.label);

  final String label;
}

/// Summary badge classification derived from the three orthogonal axes above
/// so demo poses, fingerspelling, and missing signs are never mislabeled as
/// verified ISL translations.
enum IslGestureValidationStatus {
  verifiedIsl('Verified ISL Animation'),
  pendingReviewDraft('Pending ISL Review – Not Validated'),
  demoTestOnly('Demo / Test Animation'),
  fingerspellingFallback('Fingerspelling Fallback'),
  unsupported('Unsupported Vocabulary');

  const IslGestureValidationStatus(this.label);

  final String label;
}

/// Explicit 3-axis status report for a single runtime [SignToken].
@immutable
class SignTokenResolution {
  const SignTokenResolution({
    required this.token,
    required this.mappingStatus,
    required this.animationStatus,
    required this.validationStatus,
    required this.summaryStatus,
    required this.explanation,
  });

  final SignToken token;
  final IslMappingStatus mappingStatus;
  final AnimationAssetStatus animationStatus;
  final IslValidationStatus validationStatus;
  final IslGestureValidationStatus summaryStatus;
  final String explanation;

  /// Only `true` when input maps to a gloss, a licensed loadable animation
  /// exists, AND a fluent ISL signer has validated the gesture itself.
  bool get isVerifiedPlayableIsl =>
      (mappingStatus == IslMappingStatus.mappedToGloss) &&
      animationStatus == AnimationAssetStatus.availableAndLoadable &&
      validationStatus == IslValidationStatus.signerValidated;
}

/// Complete metadata descriptor for one gesture slot in SAMANVAYA's
/// expandable ISL library.
@immutable
class IslGestureDefinition {
  IslGestureDefinition({
    required this.id,
    required this.gloss,
    required this.category,
    required List<String> triggers,
    required this.assetPath,
    required List<String> requiredBones,
    required this.durationMs,
    required this.startPoseId,
    required this.endPoseId,
    required this.transitionMs,
    required this.license,
    required this.sourceAttribution,
    required this.validationStatus,
    this.mappingStatus = IslMappingStatus.unmapped,
    this.animationAssetStatus = AnimationAssetStatus.excludedPendingLicense,
    this.islValidationStatus = IslValidationStatus.unvalidated,
    this.notes,
  }) : triggers = List.unmodifiable(triggers),
       requiredBones = List.unmodifiable(requiredBones);

  final String id;
  final String gloss;
  final IslGestureCategory category;
  final List<String> triggers;
  final String? assetPath;
  final List<String> requiredBones;
  final int durationMs;
  final String startPoseId;
  final String endPoseId;
  final int transitionMs;
  final String license;
  final String sourceAttribution;
  final IslGestureValidationStatus validationStatus;
  final IslMappingStatus mappingStatus;
  final AnimationAssetStatus animationAssetStatus;
  final IslValidationStatus islValidationStatus;
  final String? notes;

  bool get isPlayableNow =>
      animationAssetStatus == AnimationAssetStatus.availableAndLoadable ||
      animationAssetStatus == AnimationAssetStatus.proceduralDemoOnly;

  bool get isVerifiedIsl =>
      animationAssetStatus == AnimationAssetStatus.availableAndLoadable &&
      islValidationStatus == IslValidationStatus.signerValidated;
}
