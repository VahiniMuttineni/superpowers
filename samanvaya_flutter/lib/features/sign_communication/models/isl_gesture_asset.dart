import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../services/humanoid_avatar_config.dart';
import 'isl_animation_clip.dart';

/// Allowed origin types for a `samanvaya.isl_gesture.v2` asset.
///
/// Unlicensed Sign-Kit or raw redistributed Mixamo sources are intentionally
/// excluded from this enum so they cannot pass validation.
enum IslGestureSourceType {
  originalSignerVideo('original_signer_video'),
  originalBlenderAuthoring('original_blender_authoring'),
  licensedMocap('licensed_mocap'),
  pipelineTestFixture('pipeline_test_fixture');

  const IslGestureSourceType(this.wireValue);
  final String wireValue;

  static IslGestureSourceType parse(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final value in IslGestureSourceType.values) {
      if (value.wireValue == normalized) {
        return value;
      }
    }
    throw FormatException('Disallowed or unknown gesture sourceType "$raw".');
  }
}

/// Signer validation lifecycle stored inside a v2 gesture asset.
enum IslAssetValidationStatus {
  unvalidated('unvalidated'),
  awaitingSignerReference('awaiting_signer_reference'),
  pendingReview('pending_review'),
  signerValidated('signer_validated'),
  rejected('rejected');

  const IslAssetValidationStatus(this.wireValue);
  final String wireValue;

  static IslAssetValidationStatus parse(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final value in IslAssetValidationStatus.values) {
      if (value.wireValue == normalized) {
        return value;
      }
    }
    throw FormatException('Invalid signer validation status "$raw".');
  }
}

/// Provenance and redistribution metadata for a v2 ISL gesture asset.
@immutable
class IslGestureProvenance {
  const IslGestureProvenance({
    required this.sourceType,
    required this.license,
    required this.creator,
    required this.attribution,
    required this.consentConfirmed,
    this.referenceAssetSha256,
    this.sourceUrl,
  });

  factory IslGestureProvenance.fromJson(Map<String, dynamic> json) {
    final sourceType = IslGestureSourceType.parse(
      (json['sourceType'] as String?) ?? '',
    );
    final license = (json['license'] as String?)?.trim() ?? '';
    final creator = (json['creator'] as String?)?.trim() ?? '';
    final attribution = (json['attribution'] as String?)?.trim() ?? '';
    final consentConfirmed = json['consentConfirmed'] as bool? ?? false;

    if (license.isEmpty || creator.isEmpty || attribution.isEmpty) {
      throw const FormatException(
        'Gesture provenance requires license, creator, and attribution.',
      );
    }

    return IslGestureProvenance(
      sourceType: sourceType,
      license: license,
      creator: creator,
      attribution: attribution,
      consentConfirmed: consentConfirmed,
      referenceAssetSha256: (json['referenceAssetSha256'] as String?)?.trim(),
      sourceUrl: (json['sourceUrl'] as String?)?.trim(),
    );
  }

  final IslGestureSourceType sourceType;
  final String license;
  final String creator;
  final String attribution;
  final bool consentConfirmed;
  final String? referenceAssetSha256;
  final String? sourceUrl;

  /// True only for licensed non-fixture assets with consent recorded when
  /// derived from a signer video.
  bool get isRedistributableProductionAsset {
    if (sourceType == IslGestureSourceType.pipelineTestFixture) {
      return false;
    }
    if (sourceType == IslGestureSourceType.originalSignerVideo &&
        !consentConfirmed) {
      return false;
    }
    final lower = license.toLowerCase();
    return lower.contains('cc0') ||
        lower.contains('cc-by') ||
        lower.contains('cc by') ||
        lower.contains('mit') ||
        lower.contains('apache') ||
        lower.contains('original project');
  }
}

/// Independent ISL signer review record stored inside a v2 gesture asset.
@immutable
class IslSignerValidationRecord {
  const IslSignerValidationRecord({
    required this.status,
    this.reviewerName,
    this.reviewerRole,
    this.validatedAt,
    this.dialectNotes,
    this.evidenceNotes,
  });

  factory IslSignerValidationRecord.fromJson(Map<String, dynamic> json) {
    return IslSignerValidationRecord(
      status: IslAssetValidationStatus.parse((json['status'] as String?) ?? ''),
      reviewerName: (json['reviewerName'] as String?)?.trim(),
      reviewerRole: (json['reviewerRole'] as String?)?.trim(),
      validatedAt: (json['validatedAt'] as String?)?.trim(),
      dialectNotes: (json['dialectNotes'] as String?)?.trim(),
      evidenceNotes: (json['evidenceNotes'] as String?)?.trim(),
    );
  }

  final IslAssetValidationStatus status;
  final String? reviewerName;
  final String? reviewerRole;
  final String? validatedAt;
  final String? dialectNotes;
  final String? evidenceNotes;

  bool get isSignerValidated =>
      status == IslAssetValidationStatus.signerValidated &&
      (reviewerName?.isNotEmpty ?? false) &&
      (validatedAt?.isNotEmpty ?? false);
}

/// Target avatar rig compatibility block verifying exact GLB identity.
@immutable
class IslRigCompatibility {
  IslRigCompatibility({
    required this.modelAssetPath,
    required this.sha256,
    required this.boneConvention,
    required List<String> requiredBones,
    required Map<String, String> resolvedAliases,
  }) : requiredBones = List.unmodifiable(requiredBones),
       resolvedAliases = Map.unmodifiable(resolvedAliases);

  factory IslRigCompatibility.fromJson(Map<String, dynamic> json) {
    final modelAssetPath = (json['modelAssetPath'] as String?)?.trim() ?? '';
    final sha256 = (json['sha256'] as String?)?.trim().toLowerCase() ?? '';
    final boneConvention = (json['boneConvention'] as String?)?.trim() ?? '';
    final requiredBones = (json['requiredBones'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .toList();
    final rawAliases = json['resolvedAliases'] as Map<String, dynamic>? ?? {};
    final resolvedAliases = <String, String>{
      for (final entry in rawAliases.entries)
        if (entry.value is String) entry.key: entry.value as String,
    };

    if (modelAssetPath.isEmpty || sha256.length != 64) {
      throw const FormatException(
        'Gesture rig block requires modelAssetPath and 64-char sha256.',
      );
    }

    return IslRigCompatibility(
      modelAssetPath: modelAssetPath,
      sha256: sha256,
      boneConvention: boneConvention,
      requiredBones: requiredBones,
      resolvedAliases: resolvedAliases,
    );
  }

  final String modelAssetPath;
  final String sha256;
  final String boneConvention;
  final List<String> requiredBones;
  final Map<String, String> resolvedAliases;

  bool get matchesRealisticCc0Rig =>
      sha256 == HumanoidAvatarAssets.realisticAvatarSha256;
}

/// Non-manual ISL grammar cue (head nod, eyebrow raise, gaze, mouthing).
@immutable
class IslNonManualMarker {
  const IslNonManualMarker({
    required this.timeMs,
    required this.feature,
    required this.value,
    this.intensity = 1.0,
  });

  factory IslNonManualMarker.fromJson(Map<String, dynamic> json) {
    return IslNonManualMarker(
      timeMs: (json['timeMs'] as num?)?.toInt() ?? 0,
      feature: (json['feature'] as String?)?.trim() ?? '',
      value: (json['value'] as String?)?.trim() ?? '',
      intensity: (json['intensity'] as num?)?.toDouble() ?? 1.0,
    );
  }

  final int timeMs;
  final String feature;
  final String value;
  final double intensity;
}

/// Version 2 SAMANVAYA gesture asset (`samanvaya.isl_gesture.v2`) combining
/// timed quaternion keyframes, non-manual cues, rig SHA verification,
/// licensing provenance, and independent ISL signer sign-off.
@immutable
class IslGestureAsset {
  IslGestureAsset({
    required this.schemaVersion,
    required this.gestureId,
    required this.gloss,
    required this.category,
    required List<String> triggers,
    required this.isWordTranslation,
    required this.rig,
    required this.totalDurationMs,
    required this.transitionInMs,
    required this.transitionOutMs,
    required this.startPoseId,
    required this.endPoseId,
    required this.keyframeCount,
    required List<IslNonManualMarker> nonManualMarkers,
    required this.provenance,
    required this.signerValidation,
    required this.runtimeClip,
  }) : triggers = List.unmodifiable(triggers),
       nonManualMarkers = List.unmodifiable(nonManualMarkers);

  static const String currentSchemaVersion = 'samanvaya.isl_gesture.v2';

  factory IslGestureAsset.fromJsonString(String jsonString) {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('v2 gesture asset root must be an object.');
    }
    return IslGestureAsset.fromJson(decoded);
  }

  factory IslGestureAsset.fromJson(Map<String, dynamic> json) {
    final schemaVersion = (json['schemaVersion'] as String?)?.trim() ?? '';
    if (schemaVersion != currentSchemaVersion) {
      throw FormatException(
        'Unsupported gesture schema "$schemaVersion"; expected "$currentSchemaVersion".',
      );
    }

    final gestureId = (json['gestureId'] as String?)?.trim() ?? '';
    final gloss = (json['gloss'] as String?)?.trim() ?? '';
    final category = (json['category'] as String?)?.trim() ?? '';
    if (gestureId.isEmpty || gloss.isEmpty || category.isEmpty) {
      throw const FormatException(
        'v2 gesture asset requires gestureId, gloss, and category.',
      );
    }

    final triggers = (json['triggers'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .map((t) => t.trim().toLowerCase())
        .where((t) => t.isNotEmpty)
        .toList();
    final isWordTranslation = json['isWordTranslation'] as bool? ?? false;

    final rigJson = json['rig'];
    final timingJson = json['timing'];
    final provenanceJson = json['provenance'];
    final validationJson = json['signerValidation'];
    final clipJson = json['runtimeClip'];
    final rawKeyframes = json['keyframes'];
    if (rigJson is! Map<String, dynamic> ||
        timingJson is! Map<String, dynamic> ||
        provenanceJson is! Map<String, dynamic> ||
        validationJson is! Map<String, dynamic> ||
        clipJson is! Map<String, dynamic> ||
        rawKeyframes is! List ||
        rawKeyframes.isEmpty) {
      throw const FormatException(
        'v2 gesture asset missing required rig, timing, keyframes, provenance, signerValidation, or runtimeClip block.',
      );
    }

    final markers = <IslNonManualMarker>[
      for (final rawMarker
          in (json['nonManualMarkers'] as List<dynamic>? ?? const []))
        if (rawMarker is Map<String, dynamic>)
          IslNonManualMarker.fromJson(rawMarker),
    ];

    return IslGestureAsset(
      schemaVersion: schemaVersion,
      gestureId: gestureId,
      gloss: gloss,
      category: category,
      triggers: triggers,
      isWordTranslation: isWordTranslation,
      rig: IslRigCompatibility.fromJson(rigJson),
      totalDurationMs: (timingJson['totalDurationMs'] as num?)?.toInt() ?? 0,
      transitionInMs: (timingJson['transitionInMs'] as num?)?.toInt() ?? 0,
      transitionOutMs: (timingJson['transitionOutMs'] as num?)?.toInt() ?? 0,
      startPoseId:
          (timingJson['startPoseId'] as String?)?.trim() ?? 'NEUTRAL_RELAXED',
      endPoseId:
          (timingJson['endPoseId'] as String?)?.trim() ?? 'NEUTRAL_RELAXED',
      keyframeCount: rawKeyframes.length,
      nonManualMarkers: markers,
      provenance: IslGestureProvenance.fromJson(provenanceJson),
      signerValidation: IslSignerValidationRecord.fromJson(validationJson),
      runtimeClip: IslAnimationClip.fromJson(clipJson),
    );
  }

  final String schemaVersion;
  final String gestureId;
  final String gloss;
  final String category;
  final List<String> triggers;
  final bool isWordTranslation;
  final IslRigCompatibility rig;
  final int totalDurationMs;
  final int transitionInMs;
  final int transitionOutMs;
  final String startPoseId;
  final String endPoseId;
  final int keyframeCount;
  final List<IslNonManualMarker> nonManualMarkers;
  final IslGestureProvenance provenance;
  final IslSignerValidationRecord signerValidation;
  final IslAnimationClip runtimeClip;

  /// Only `true` when the gesture is a word translation, redistributable,
  /// matches the CC0 avatar SHA-256, has non-empty keyframes, AND has a
  /// completed independent ISL signer sign-off.
  bool get isEligibleForProductionTranslation =>
      isWordTranslation &&
      keyframeCount > 0 &&
      runtimeClip.stages.isNotEmpty &&
      rig.matchesRealisticCc0Rig &&
      provenance.isRedistributableProductionAsset &&
      signerValidation.isSignerValidated;

  IslAnimationClip toRuntimeClip() => runtimeClip;
}
