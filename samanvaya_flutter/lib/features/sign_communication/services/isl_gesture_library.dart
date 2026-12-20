import 'package:flutter/foundation.dart';

import '../models/isl_gesture_definition.dart';
import '../models/sign_token.dart';
import 'bundled_text_to_sign_service.dart';
import 'humanoid_avatar_config.dart';
import 'pending_review_drafts.dart';
import 'text_to_sign_service.dart';

/// Aggregated honest counts for a single [IslGestureCategory].
@immutable
class IslCategorySummary {
  const IslCategorySummary({
    required this.category,
    required this.verifiedCount,
    required this.pendingReviewCount,
    required this.demoCount,
    required this.fingerspellingCount,
    required this.unsupportedCount,
  });

  final IslGestureCategory category;
  final int verifiedCount;
  final int pendingReviewCount;
  final int demoCount;
  final int fingerspellingCount;
  final int unsupportedCount;

  int get totalEntries =>
      verifiedCount +
      pendingReviewCount +
      demoCount +
      fingerspellingCount +
      unsupportedCount;
  int get playableCount =>
      verifiedCount + pendingReviewCount + demoCount + fingerspellingCount;
}

/// Expandable catalog organizing ISL gesture definitions across all 11
/// communication categories while keeping three concepts strictly separate:
/// 1. Vocabulary mapping (`IslMappingStatus`)
/// 2. Animation asset availability (`AnimationAssetStatus`)
/// 3. Independent ISL signer validation (`IslValidationStatus`)
///
/// New licensed animation clips registered through [BundledTextToSignService]
/// automatically surface here without redesigning the Text-to-Sign screen.
class IslGestureLibrary {
  IslGestureLibrary({required List<IslGestureDefinition> entries})
    : entries = List.unmodifiable(entries);

  /// Builds the live library view from the active [TextToSignService].
  ///
  /// Only entries carrying `isSignerValidated: true` AND a loadable asset path
  /// are promoted to [IslGestureValidationStatus.verifiedIsl]. Loadable clips
  /// without signer validation remain explicitly marked
  /// [IslValidationStatus.pendingReview].
  factory IslGestureLibrary.fromTextToSignService(TextToSignService service) {
    final definitions = <IslGestureDefinition>[_technicalTestPoseDefinition()];

    final loadedWordGlosses = <String>{};
    if (service is BundledTextToSignService &&
        service.isAnimationPackAvailable) {
      for (final word in service.wordEntries) {
        final normalized = word.gloss.trim().toUpperCase();
        if (normalized.isEmpty) {
          continue;
        }
        loadedWordGlosses.add(normalized);
        definitions.add(
          IslGestureDefinition(
            id: 'isl.bundled.${normalized.toLowerCase()}',
            gloss: normalized,
            category: _inferCategory(normalized),
            triggers: word.triggers,
            assetPath: word.assetPath,
            requiredBones: _standardUpperBodyBones,
            durationMs: word.durationMs,
            startPoseId: 'NEUTRAL_RELAXED',
            endPoseId: 'NEUTRAL_RELAXED',
            transitionMs: 150,
            license: 'Verified bundled manifest clip',
            sourceAttribution: 'SAMANVAYA ISL vocabulary manifest',
            mappingStatus: IslMappingStatus.mappedToGloss,
            animationAssetStatus: AnimationAssetStatus.availableAndLoadable,
            islValidationStatus: word.isSignerValidated
                ? IslValidationStatus.signerValidated
                : IslValidationStatus.pendingReview,
            validationStatus: word.isSignerValidated
                ? IslGestureValidationStatus.verifiedIsl
                : IslGestureValidationStatus.unsupported,
            notes: word.isSignerValidated
                ? 'Loadable clip validated by a fluent ISL signer.'
                : 'Loadable clip present, awaiting independent ISL signer review.',
          ),
        );
      }

      for (final alpha in service.alphabetEntries) {
        final upper = alpha.letter.trim().toUpperCase();
        if (upper.isEmpty) {
          continue;
        }
        definitions.add(
          IslGestureDefinition(
            id: 'isl.alphabet.${upper.toLowerCase()}',
            gloss: upper,
            category: IslGestureCategory.alphabet,
            triggers: [upper.toLowerCase()],
            assetPath: alpha.assetPath,
            requiredBones: _standardUpperBodyBones,
            durationMs: alpha.durationMs,
            startPoseId: 'NEUTRAL_RELAXED',
            endPoseId: 'NEUTRAL_RELAXED',
            transitionMs: 120,
            license: 'Verified bundled manifest clip',
            sourceAttribution: 'SAMANVAYA ISL vocabulary manifest',
            mappingStatus: IslMappingStatus.fingerspellingFallback,
            animationAssetStatus: AnimationAssetStatus.availableAndLoadable,
            islValidationStatus: alpha.isSignerValidated
                ? IslValidationStatus.signerValidated
                : IslValidationStatus.pendingReview,
            validationStatus: IslGestureValidationStatus.fingerspellingFallback,
            notes: 'Letter spelling fallback only; not word translation.',
          ),
        );
      }
    }

    for (final slot in _plannedCatalogSlots) {
      if (loadedWordGlosses.contains(slot.gloss)) {
        continue;
      }
      final draft = PendingReviewDrafts.lookup(slot.gloss);
      if (draft != null) {
        definitions.add(
          IslGestureDefinition(
            id: draft.gestureId,
            gloss: draft.gloss,
            category: slot.category,
            triggers: draft.triggers,
            assetPath: 'drafts/${draft.gestureId}.v2.json',
            requiredBones: _standardUpperBodyBones,
            durationMs: draft.durationMs,
            startPoseId: 'NEUTRAL_SIGNING_READY',
            endPoseId: 'NEUTRAL_SIGNING_READY',
            transitionMs: 420,
            license: draft.license,
            sourceAttribution: draft.attribution,
            mappingStatus: IslMappingStatus.mappedToGloss,
            animationAssetStatus: AnimationAssetStatus.availableAndLoadable,
            islValidationStatus: IslValidationStatus.pendingReview,
            validationStatus: IslGestureValidationStatus.pendingReviewDraft,
            notes: '${draft.reviewBannerLabel}. ${draft.missingHandFramesNote}',
          ),
        );
      } else {
        definitions.add(slot);
      }
    }

    return IslGestureLibrary(entries: definitions);
  }

  static const String technicalTestPoseId = 'demo.technical_test_pose';
  static const String technicalTestPoseGloss = 'TECHNICAL_TEST_POSE (Not ISL)';

  static const List<String> _standardUpperBodyBones = [
    'mixamorigNeck',
    'mixamorigLeftArm',
    'mixamorigLeftForeArm',
    'mixamorigLeftHand',
    'mixamorigRightArm',
    'mixamorigRightForeArm',
    'mixamorigRightHand',
  ];

  static IslGestureDefinition _technicalTestPoseDefinition() {
    final demoClip = HumanoidAvatarAssets.technicalTestPoseClip();
    return IslGestureDefinition(
      id: technicalTestPoseId,
      gloss: technicalTestPoseGloss,
      category: IslGestureCategory.commonPhrases,
      triggers: const [],
      assetPath: null,
      requiredBones: demoClip.referencedBones.toList(growable: false),
      durationMs: demoClip.durationMs,
      startPoseId: 'NEUTRAL_RELAXED',
      endPoseId: 'NEUTRAL_RELAXED',
      transitionMs: 150,
      license: 'CC0 1.0 humanoid rig (ffunch/vrm-avatar-maker) · original pose',
      sourceAttribution: 'SAMANVAYA Member 3 (procedural renderer test)',
      mappingStatus: IslMappingStatus.unmapped,
      animationAssetStatus: AnimationAssetStatus.proceduralDemoOnly,
      islValidationStatus: IslValidationStatus.notIslDemo,
      validationStatus: IslGestureValidationStatus.demoTestOnly,
      notes:
          'Demonstrates arm, wrist, and finger articulation on the CC0 avatar. '
          'Not a verified ISL sign.',
    );
  }

  /// Honest planned slots across all 11 categories. Notice `HELLO` and
  /// `NAMASTE` are intentionally distinct — `"hello"` is never silently
  /// treated as equivalent to `NAMASTE`.
  static final List<IslGestureDefinition> _plannedCatalogSlots = [
    _planned(
      'isl.alphabet.a_to_z',
      'A–Z',
      IslGestureCategory.alphabet,
      const ['a', 'z'],
      'Excluded pending redistribution license verification.',
    ),
    _planned(
      'isl.numbers.0_to_9',
      '0–9',
      IslGestureCategory.numbers,
      const ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'],
      'Not yet authored or retargeted for the CC0 rig.',
    ),
    _planned(
      'isl.greetings.hello',
      'HELLO',
      IslGestureCategory.greetings,
      const ['hello', 'hi'],
      'No licensed, signer-validated HELLO animation exists yet; kept separate from NAMASTE.',
      assetStatus: AnimationAssetStatus.missingAsset,
    ),
    _planned(
      'isl.greetings.namaste',
      'NAMASTE',
      IslGestureCategory.greetings,
      const ['namaste', 'namasthe'],
      'Awaiting consented fluent ISL signer reference (see drafts/NAMASTE.intake.json).',
      assetStatus: AnimationAssetStatus.missingAsset,
    ),
    _planned(
      'isl.greetings.thank_you',
      'THANK_YOU',
      IslGestureCategory.greetings,
      const ['thank you', 'thanks'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
    _planned(
      'isl.greetings.good_morning',
      'GOOD_MORNING',
      IslGestureCategory.greetings,
      const ['good morning'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
    _planned(
      'isl.greetings.good_night',
      'GOOD_NIGHT',
      IslGestureCategory.greetings,
      const ['good night'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
    _planned(
      'isl.greetings.how_are_you',
      'HOW_ARE_YOU',
      IslGestureCategory.greetings,
      const ['how are you'],
      'Deferred from Phase B4 drafts: requires Phase B2 WH-question facial morph targets and a cleaner two-handed source clip.',
      assetStatus: AnimationAssetStatus.missingAsset,
    ),
    _planned(
      'isl.people.person',
      'PERSON',
      IslGestureCategory.people,
      const ['person'],
      'Pending upstream redistribution license verification.',
    ),
    _planned(
      'isl.people.you',
      'YOU',
      IslGestureCategory.people,
      const ['you'],
      'Pending upstream redistribution license verification.',
    ),
    _planned(
      'isl.everyday.time',
      'TIME',
      IslGestureCategory.everyday,
      const ['time'],
      'Pending upstream redistribution license verification.',
    ),
    _planned(
      'isl.everyday.please',
      'PLEASE',
      IslGestureCategory.everyday,
      const ['please'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
    _planned(
      'isl.food.water',
      'WATER',
      IslGestureCategory.foodAndDrink,
      const ['water'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
    _planned(
      'isl.food.food',
      'FOOD',
      IslGestureCategory.foodAndDrink,
      const ['food', 'eat'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
    _planned(
      'isl.health.doctor',
      'DOCTOR',
      IslGestureCategory.healthMedical,
      const ['doctor'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
    _planned(
      'isl.health.pain',
      'PAIN',
      IslGestureCategory.healthMedical,
      const ['pain', 'hurt'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
    _planned(
      'isl.travel.home',
      'HOME',
      IslGestureCategory.travelDirections,
      const ['home'],
      'Pending upstream redistribution license verification.',
    ),
    _planned(
      'isl.travel.wait',
      'WAIT',
      IslGestureCategory.travelDirections,
      const ['wait'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
    _planned(
      'isl.education.learn',
      'LEARN',
      IslGestureCategory.education,
      const ['learn', 'study'],
      'Not yet authored or retargeted for the CC0 rig.',
    ),
    _planned(
      'isl.emergency.help',
      'HELP',
      IslGestureCategory.emergency,
      const ['help'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
    _planned(
      'isl.emergency.stop',
      'STOP',
      IslGestureCategory.emergency,
      const ['stop'],
      'Requires licensed, signer-validated ISL animation clip.',
    ),
  ];

  static IslGestureDefinition _planned(
    String id,
    String gloss,
    IslGestureCategory category,
    List<String> triggers,
    String note, {
    AnimationAssetStatus assetStatus =
        AnimationAssetStatus.excludedPendingLicense,
  }) {
    return IslGestureDefinition(
      id: id,
      gloss: gloss,
      category: category,
      triggers: triggers,
      assetPath: null,
      requiredBones: _standardUpperBodyBones,
      durationMs: 1200,
      startPoseId: 'NEUTRAL_RELAXED',
      endPoseId: 'NEUTRAL_RELAXED',
      transitionMs: 150,
      license: assetStatus == AnimationAssetStatus.excludedPendingLicense
          ? 'Excluded pending upstream license confirmation'
          : 'Not authored — consented signer reference & license required',
      sourceAttribution: 'Unassigned (planned slot)',
      validationStatus: IslGestureValidationStatus.unsupported,
      mappingStatus: IslMappingStatus.unmapped,
      animationAssetStatus: assetStatus,
      islValidationStatus: IslValidationStatus.unvalidated,
      notes: note,
    );
  }

  /// Looks up a planned catalog slot by gloss or accepted spelling trigger
  /// (e.g., `"namasthe"` -> `NAMASTE`) without claiming an animation exists.
  static IslGestureDefinition? lookupPlannedSlot(String rawInput) {
    final needle = rawInput.trim().toLowerCase();
    if (needle.isEmpty) {
      return null;
    }
    for (final slot in _plannedCatalogSlots) {
      if (slot.gloss.toLowerCase() == needle ||
          slot.triggers.any((t) => t.toLowerCase() == needle)) {
        return slot;
      }
    }
    return null;
  }

  static IslGestureCategory _inferCategory(String gloss) {
    return switch (gloss) {
      'HELLO' ||
      'NAMASTE' ||
      'THANK_YOU' ||
      'SORRY' => IslGestureCategory.greetings,
      'PERSON' || 'YOU' => IslGestureCategory.people,
      'WATER' || 'FOOD' => IslGestureCategory.foodAndDrink,
      'DOCTOR' || 'PAIN' => IslGestureCategory.healthMedical,
      'HOME' || 'WAIT' => IslGestureCategory.travelDirections,
      'HELP' || 'STOP' => IslGestureCategory.emergency,
      _ => IslGestureCategory.everyday,
    };
  }

  final List<IslGestureDefinition> entries;

  int get verifiedCount => entries.where((e) => e.isVerifiedIsl).length;

  int get pendingReviewCount => entries
      .where(
        (e) =>
            e.animationAssetStatus ==
                AnimationAssetStatus.availableAndLoadable &&
            e.islValidationStatus == IslValidationStatus.pendingReview &&
            e.validationStatus !=
                IslGestureValidationStatus.fingerspellingFallback,
      )
      .length;

  int get demoCount => entries
      .where(
        (e) =>
            e.animationAssetStatus == AnimationAssetStatus.proceduralDemoOnly,
      )
      .length;

  int get fingerspellingCount => entries
      .where(
        (e) =>
            e.validationStatus ==
            IslGestureValidationStatus.fingerspellingFallback,
      )
      .length;

  int get unsupportedCount => entries
      .where(
        (e) =>
            e.animationAssetStatus ==
                AnimationAssetStatus.excludedPendingLicense ||
            e.animationAssetStatus == AnimationAssetStatus.missingAsset,
      )
      .length;

  List<IslGestureDefinition> entriesForCategory(IslGestureCategory category) {
    return entries.where((e) => e.category == category).toList(growable: false);
  }

  List<IslCategorySummary> get categorySummaries {
    return [
      for (final category in IslGestureCategory.values)
        IslCategorySummary(
          category: category,
          verifiedCount: entries
              .where((e) => e.category == category && e.isVerifiedIsl)
              .length,
          pendingReviewCount: entries
              .where(
                (e) =>
                    e.category == category &&
                    e.animationAssetStatus ==
                        AnimationAssetStatus.availableAndLoadable &&
                    e.islValidationStatus ==
                        IslValidationStatus.pendingReview &&
                    e.validationStatus !=
                        IslGestureValidationStatus.fingerspellingFallback,
              )
              .length,
          demoCount: entries
              .where(
                (e) =>
                    e.category == category &&
                    e.animationAssetStatus ==
                        AnimationAssetStatus.proceduralDemoOnly,
              )
              .length,
          fingerspellingCount: entries
              .where(
                (e) =>
                    e.category == category &&
                    e.validationStatus ==
                        IslGestureValidationStatus.fingerspellingFallback,
              )
              .length,
          unsupportedCount: entries
              .where(
                (e) =>
                    e.category == category &&
                    (e.animationAssetStatus ==
                            AnimationAssetStatus.excludedPendingLicense ||
                        e.animationAssetStatus ==
                            AnimationAssetStatus.missingAsset),
              )
              .length,
        ),
    ];
  }

  /// Resolves a runtime [SignToken] into the three distinct honesty axes.
  static SignTokenResolution resolveToken(
    SignToken token, {
    required bool isMockMode,
    required bool usesFingerspellingFallback,
    bool isSignerValidated = false,
    bool isClipPackExcluded = false,
    String? sourceWord,
  }) {
    if (token.gloss == technicalTestPoseGloss) {
      return SignTokenResolution(
        token: token,
        mappingStatus: IslMappingStatus.unmapped,
        animationStatus: AnimationAssetStatus.proceduralDemoOnly,
        validationStatus: IslValidationStatus.notIslDemo,
        summaryStatus: IslGestureValidationStatus.demoTestOnly,
        explanation:
            'Procedural renderer test pose only — demonstrates rig articulation, not a verified ISL sign.',
      );
    }

    if (usesFingerspellingFallback && !token.isSupported) {
      return SignTokenResolution(
        token: token,
        mappingStatus: IslMappingStatus.fingerspellingFallback,
        animationStatus: token.assetPath != null
            ? AnimationAssetStatus.availableAndLoadable
            : AnimationAssetStatus.excludedPendingLicense,
        validationStatus: IslValidationStatus.unvalidated,
        summaryStatus: IslGestureValidationStatus.fingerspellingFallback,
        explanation:
            'Letter-by-letter fingerspelling fallback for "${token.gloss}"; not a word or sentence translation.',
      );
    }

    if (!token.isSupported || token.assetPath == null) {
      final draft =
          PendingReviewDrafts.lookup(sourceWord ?? '') ??
          PendingReviewDrafts.lookup(token.gloss);
      if (draft != null) {
        return SignTokenResolution(
          token: token,
          mappingStatus: IslMappingStatus.mappedToGloss,
          animationStatus: AnimationAssetStatus.availableAndLoadable,
          validationStatus: IslValidationStatus.pendingReview,
          summaryStatus: IslGestureValidationStatus.pendingReviewDraft,
          explanation:
              '${draft.reviewBannerLabel}. ${draft.sourceName} — not yet '
              'validated by a fluent ISL signer.',
        );
      }
      final planned =
          lookupPlannedSlot(sourceWord ?? '') ?? lookupPlannedSlot(token.gloss);
      final isKnownGloss = planned != null;
      final AnimationAssetStatus assetStatus;
      if (planned != null) {
        assetStatus = planned.animationAssetStatus;
      } else {
        assetStatus = isClipPackExcluded
            ? AnimationAssetStatus.excludedPendingLicense
            : AnimationAssetStatus.missingAsset;
      }
      final explanation = isKnownGloss
          ? assetStatus == AnimationAssetStatus.excludedPendingLicense
                ? 'Vocabulary recognized as "${planned.gloss}", but its clip is excluded pending upstream licensing. No gesture was performed.'
                : 'Vocabulary recognized as "${planned.gloss}", awaiting a consented signer reference and licensed animation clip. No gesture was performed.'
          : 'No licensed, validated ISL animation is available for "${token.gloss}". No gesture was performed.';
      return SignTokenResolution(
        token: token,
        mappingStatus: isKnownGloss
            ? IslMappingStatus.mappedToGloss
            : IslMappingStatus.unmapped,
        animationStatus: assetStatus,
        validationStatus: IslValidationStatus.unvalidated,
        summaryStatus: IslGestureValidationStatus.unsupported,
        explanation: explanation,
      );
    }

    if (isMockMode) {
      final normalizedWord = sourceWord?.trim().toLowerCase();
      final isSynonymCollapse =
          normalizedWord != null &&
          normalizedWord.isNotEmpty &&
          normalizedWord != token.gloss.toLowerCase();
      return SignTokenResolution(
        token: token,
        mappingStatus: isSynonymCollapse
            ? IslMappingStatus.synonymMapped
            : IslMappingStatus.mappedToGloss,
        animationStatus: AnimationAssetStatus.missingAsset,
        validationStatus: IslValidationStatus.unvalidated,
        summaryStatus: IslGestureValidationStatus.demoTestOnly,
        explanation:
            'Phase 1 mock metadata only (${token.assetPath} is not bundled in assets). Not a playable or validated ISL sign.',
      );
    }

    return SignTokenResolution(
      token: token,
      mappingStatus: IslMappingStatus.mappedToGloss,
      animationStatus: AnimationAssetStatus.availableAndLoadable,
      validationStatus: isSignerValidated
          ? IslValidationStatus.signerValidated
          : IslValidationStatus.pendingReview,
      summaryStatus: isSignerValidated
          ? IslGestureValidationStatus.verifiedIsl
          : IslGestureValidationStatus.unsupported,
      explanation: isSignerValidated
          ? 'Bundled animation clip validated by a fluent ISL signer.'
          : 'Loadable animation asset exists, awaiting independent ISL signer validation.',
    );
  }

  /// Convenience wrapper returning the summary status badge for [token].
  static IslGestureValidationStatus classifyToken(
    SignToken token, {
    required bool isMockMode,
    required bool usesFingerspellingFallback,
    bool isSignerValidated = false,
  }) {
    return resolveToken(
      token,
      isMockMode: isMockMode,
      usesFingerspellingFallback: usesFingerspellingFallback,
      isSignerValidated: isSignerValidated,
    ).summaryStatus;
  }
}
