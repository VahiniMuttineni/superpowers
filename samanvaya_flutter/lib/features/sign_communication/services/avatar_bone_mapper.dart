import 'package:flutter/foundation.dart';

import '../models/isl_animation_clip.dart';

/// Result of validating keyframe bone references against a target avatar rig.
@immutable
class BoneMappingValidationResult {
  BoneMappingValidationResult({
    required Map<String, String> resolvedBones,
    required List<String> invalidBones,
  }) : resolvedBones = Map.unmodifiable(resolvedBones),
       invalidBones = List.unmodifiable(invalidBones);

  /// Maps keyframe bone identifier -> matched rig node name.
  final Map<String, String> resolvedBones;

  /// Keyframe bone identifiers that were malformed or missing in the target rig.
  final List<String> invalidBones;

  bool get isFullyCompatible => invalidBones.isEmpty;
}

/// Validates and maps Mixamo-style animation bone names (`mixamorigLeftArm`)
/// to glTF rig node names (supporting `mixamorig:LeftArm`, stripped names,
/// and standard VRM/humanoid aliases).
class AvatarBoneMapper {
  const AvatarBoneMapper();

  static const Set<String> knownAnimationBones = {
    'mixamorigNeck',
    'mixamorigLeftArm',
    'mixamorigLeftForeArm',
    'mixamorigLeftHand',
    'mixamorigLeftHandThumb1',
    'mixamorigLeftHandThumb2',
    'mixamorigLeftHandThumb3',
    'mixamorigLeftHandIndex1',
    'mixamorigLeftHandIndex2',
    'mixamorigLeftHandIndex3',
    'mixamorigLeftHandMiddle1',
    'mixamorigLeftHandMiddle2',
    'mixamorigLeftHandMiddle3',
    'mixamorigLeftHandRing1',
    'mixamorigLeftHandRing2',
    'mixamorigLeftHandRing3',
    'mixamorigLeftHandPinky1',
    'mixamorigLeftHandPinky2',
    'mixamorigLeftHandPinky3',
    'mixamorigRightArm',
    'mixamorigRightForeArm',
    'mixamorigRightHand',
    'mixamorigRightHandThumb1',
    'mixamorigRightHandThumb2',
    'mixamorigRightHandThumb3',
    'mixamorigRightHandIndex1',
    'mixamorigRightHandIndex2',
    'mixamorigRightHandIndex3',
    'mixamorigRightHandMiddle1',
    'mixamorigRightHandMiddle2',
    'mixamorigRightHandMiddle3',
    'mixamorigRightHandRing1',
    'mixamorigRightHandRing2',
    'mixamorigRightHandRing3',
    'mixamorigRightHandPinky1',
    'mixamorigRightHandPinky2',
    'mixamorigRightHandPinky3',
  };

  /// Standard humanoid aliases for open-licensed VRM / CC0 rigs (including
  /// all 37 Unreal/MakeHuman-style bones used by `samanvaya_office_man_cc0.glb`)
  /// when bone names do not use the `mixamorig` prefix.
  static const Map<String, List<String>> _humanoidAliases = {
    'mixamorigNeck': ['neck_01', 'neck', 'Neck', 'J_Bip_C_Neck'],
    'mixamorigLeftArm': [
      'upperarm_l',
      'leftUpperArm',
      'LeftUpperArm',
      'upper_arm.L',
    ],
    'mixamorigLeftForeArm': [
      'lowerarm_l',
      'leftLowerArm',
      'LeftLowerArm',
      'forearm.L',
    ],
    'mixamorigLeftHand': ['hand_l', 'leftHand', 'LeftHand', 'hand.L'],
    'mixamorigLeftHandThumb1': ['thumb_01_l'],
    'mixamorigLeftHandThumb2': ['thumb_02_l'],
    'mixamorigLeftHandThumb3': ['thumb_03_l'],
    'mixamorigLeftHandIndex1': ['index_01_l'],
    'mixamorigLeftHandIndex2': ['index_02_l'],
    'mixamorigLeftHandIndex3': ['index_03_l'],
    'mixamorigLeftHandMiddle1': ['middle_01_l'],
    'mixamorigLeftHandMiddle2': ['middle_02_l'],
    'mixamorigLeftHandMiddle3': ['middle_03_l'],
    'mixamorigLeftHandRing1': ['ring_01_l'],
    'mixamorigLeftHandRing2': ['ring_02_l'],
    'mixamorigLeftHandRing3': ['ring_03_l'],
    'mixamorigLeftHandPinky1': ['pinky_01_l'],
    'mixamorigLeftHandPinky2': ['pinky_02_l'],
    'mixamorigLeftHandPinky3': ['pinky_03_l'],
    'mixamorigRightArm': [
      'upperarm_r',
      'rightUpperArm',
      'RightUpperArm',
      'upper_arm.R',
    ],
    'mixamorigRightForeArm': [
      'lowerarm_r',
      'rightLowerArm',
      'RightLowerArm',
      'forearm.R',
    ],
    'mixamorigRightHand': ['hand_r', 'rightHand', 'RightHand', 'hand.R'],
    'mixamorigRightHandThumb1': ['thumb_01_r'],
    'mixamorigRightHandThumb2': ['thumb_02_r'],
    'mixamorigRightHandThumb3': ['thumb_03_r'],
    'mixamorigRightHandIndex1': ['index_01_r'],
    'mixamorigRightHandIndex2': ['index_02_r'],
    'mixamorigRightHandIndex3': ['index_03_r'],
    'mixamorigRightHandMiddle1': ['middle_01_r'],
    'mixamorigRightHandMiddle2': ['middle_02_r'],
    'mixamorigRightHandMiddle3': ['middle_03_r'],
    'mixamorigRightHandRing1': ['ring_01_r'],
    'mixamorigRightHandRing2': ['ring_02_r'],
    'mixamorigRightHandRing3': ['ring_03_r'],
    'mixamorigRightHandPinky1': ['pinky_01_r'],
    'mixamorigRightHandPinky2': ['pinky_02_r'],
    'mixamorigRightHandPinky3': ['pinky_03_r'],
  };

  /// Exposes the read-only alias map used for cross-rig verification tests.
  static Map<String, List<String>> get humanoidAliases =>
      Map.unmodifiable(_humanoidAliases);

  /// Normalizes a bone name by removing Mixamo namespace colons (`:`) and
  /// surrounding whitespace.
  String normalizeBoneName(String rawBoneName) {
    return rawBoneName.trim().replaceAll(':', '');
  }

  /// Checks whether [boneName] is syntactically valid and recognized as a
  /// supported humanoid signing bone.
  bool isValidBoneIdentifier(String boneName) {
    final normalized = normalizeBoneName(boneName);
    if (normalized.isEmpty) {
      return false;
    }
    return knownAnimationBones.contains(normalized);
  }

  /// Resolves a keyframe [boneName] against the available [rigNodeNames] from
  /// a loaded glTF/GLB avatar, returning `null` if invalid or missing.
  String? resolveBoneInRig(String boneName, Iterable<String> rigNodeNames) {
    if (!isValidBoneIdentifier(boneName)) {
      return null;
    }
    final normalizedTarget = normalizeBoneName(boneName);

    final exactSet = <String, String>{};
    for (final node in rigNodeNames) {
      final cleaned = node.trim();
      if (cleaned.isNotEmpty) {
        exactSet[cleaned] = cleaned;
        exactSet[normalizeBoneName(cleaned)] = cleaned;
      }
    }

    if (exactSet.containsKey(boneName.trim())) {
      return exactSet[boneName.trim()];
    }
    if (exactSet.containsKey(normalizedTarget)) {
      return exactSet[normalizedTarget];
    }

    final aliases = _humanoidAliases[normalizedTarget];
    if (aliases != null) {
      for (final alias in aliases) {
        if (exactSet.containsKey(alias)) {
          return exactSet[alias];
        }
      }
    }
    return null;
  }

  /// Validates every bone referenced by [clip] against [rigNodeNames].
  BoneMappingValidationResult validateClipForRig(
    IslAnimationClip clip,
    Iterable<String> rigNodeNames,
  ) {
    final resolved = <String, String>{};
    final invalid = <String>[];
    for (final bone in clip.referencedBones) {
      final match = resolveBoneInRig(bone, rigNodeNames);
      if (match != null) {
        resolved[bone] = match;
      } else {
        invalid.add(bone);
      }
    }
    return BoneMappingValidationResult(
      resolvedBones: resolved,
      invalidBones: invalid,
    );
  }
}
