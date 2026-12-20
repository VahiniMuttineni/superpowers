import '../models/isl_animation_clip.dart';

/// Shared asset constants and original renderer poses for the verified CC0
/// `ffunch/vrm-avatar-maker` (`office_man`) humanoid avatar.
///
/// NOTE: The poses defined here are **original technical test poses** for
/// renderer verification only — they are NOT verified ISL signs and must never
/// be presented as linguistic ISL translations.
abstract final class HumanoidAvatarAssets {
  static const String realisticAvatarPath =
      'assets/avatar/samanvaya_office_man_cc0.glb';
  static const String stageHtmlAssetPath = 'assets/avatar/avatar_stage.html';
  static const String threeJsAssetPath = 'assets/avatar/vendor/three.min.js';
  static const String gltfLoaderAssetPath =
      'assets/avatar/vendor/GLTFLoader.js';

  /// Expected SHA-256 digest of `samanvaya_office_man_cc0.glb` (3.28 MB CC0).
  static const String realisticAvatarSha256 =
      'd468fb077ba7f30db5e07c403bc6ae179ef8165d62dcbdadd84ef0b85efddedb';

  static const int realisticAvatarByteSize = 3440148;

  /// Original relaxed signing-ready neutral stance tuned specifically for
  /// `samanvaya_office_man_cc0.glb`: elbows hang comfortably beside the lower
  /// ribs while forearms rest gently forward near upper-waist / lower-chest
  /// height with softly curved fingers so both hands stay clearly visible in
  /// the default Upper Body camera framing.
  ///
  /// Uses Mixamo-canonical bone IDs resolved through [AvatarBoneMapper] to the
  /// avatar's Unreal-style joints. Original SAMANVAYA pose (not copied from
  /// Sign-Kit's `defaultPose.js`).
  static IslAnimationClip neutralPoseClip() {
    return IslAnimationClip(
      id: 'NEUTRAL_SIGNING_READY',
      category: 'default_pose',
      durationMs: 420,
      isWordTranslation: false,
      stages: const [
        [
          IslKeyframeStep(
            bone: 'mixamorigNeck',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.x,
            targetRadians: 0.08,
            direction: IslStepDirection.positive,
          ),
          // Left arm relaxed beside lower ribs, forearm forward & slightly inward.
          IslKeyframeStep(
            bone: 'mixamorigLeftArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -0.15,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -1.18,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -1.50,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.35,
            direction: IslStepDirection.negative,
          ),
          // Soft natural finger relax on left hand.
          IslKeyframeStep(
            bone: 'mixamorigLeftHandIndex1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.12,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHandMiddle1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.14,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHandRing1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.16,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHandPinky1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.18,
            direction: IslStepDirection.negative,
          ),
          // Right arm relaxed beside lower ribs, forearm forward & slightly inward.
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.15,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.18,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 1.50,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.35,
            direction: IslStepDirection.positive,
          ),
          // Soft natural finger relax on right hand.
          IslKeyframeStep(
            bone: 'mixamorigRightHandIndex1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.12,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandMiddle1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.14,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandRing1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.16,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandPinky1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.18,
            direction: IslStepDirection.positive,
          ),
        ],
      ],
    );
  }

  /// Six-stage original single-right-arm technical renderer diagnostic clip:
  /// 1. Neutral baseline (initial applied `neutralPoseClip()`)
  /// 2. Raise right arm outward/forward
  /// 3. Bend right elbow upward in front of the shoulder
  /// 4. Tilt/rotate right wrist
  /// 5. Flex right fingers individually (thumb + index + middle + ring + pinky)
  /// 6. Return smoothly to relaxed neutral
  ///
  /// **Not a verified ISL sign.** Used strictly to verify bone mapping,
  /// quaternion slerp interpolation, wrist/finger articulation, pause/resume,
  /// stop, and neutral reset inside the Three.js `0.136.0` renderer.
  static IslAnimationClip technicalTestPoseClip() {
    return IslAnimationClip(
      id: 'TECHNICAL_TEST_POSE',
      category: 'renderer_demo',
      durationMs: 3600,
      isWordTranslation: false,
      stages: const [
        // Stage 1 -> 2: Raise right arm outward and slightly forward (left arm stays neutral).
        [
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.35,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.20,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.08,
            direction: IslStepDirection.positive,
          ),
        ],
        // Stage 2 -> 3: Bend right elbow upward and forward.
        [
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.40,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.35,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.x,
            targetRadians: 0.0,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.70,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -1.25,
            direction: IslStepDirection.negative,
          ),
        ],
        // Stage 3 -> 4: Rotate and tilt the right wrist clearly.
        [
          IslKeyframeStep(
            bone: 'mixamorigRightHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.x,
            targetRadians: 0.65,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -0.45,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.85,
            direction: IslStepDirection.negative,
          ),
        ],
        // Stage 4 -> 5: Flex individual right-hand fingers.
        [
          IslKeyframeStep(
            bone: 'mixamorigRightHandIndex1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.85,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandIndex2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.95,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandIndex3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.75,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandMiddle1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.05,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandMiddle2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.10,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandMiddle3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.90,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandRing1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.10,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandRing2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.10,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandRing3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.90,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandPinky1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.10,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandPinky2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.10,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandPinky3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.90,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -0.45,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.35,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -0.35,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -0.25,
            direction: IslStepDirection.negative,
          ),
        ],
        // Stage 5 -> 6: Return right arm, elbow, wrist, and fingers smoothly to signing-ready neutral.
        [
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.x,
            targetRadians: 0.0,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.15,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.18,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.x,
            targetRadians: 0.0,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 1.50,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.35,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.x,
            targetRadians: 0.0,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.0,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandIndex1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.12,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandIndex2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandIndex3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandMiddle1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.14,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandMiddle2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandMiddle3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandRing1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.16,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandRing2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandRing3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandPinky1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.18,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandPinky2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandPinky3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.0,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.0,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.0,
            direction: IslStepDirection.positive,
          ),
        ],
      ],
    );
  }
}
