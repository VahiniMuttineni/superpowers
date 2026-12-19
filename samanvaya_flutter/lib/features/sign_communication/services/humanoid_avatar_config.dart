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

  /// Relaxed neutral standing pose lowering both arms from the rest T-pose
  /// down beside the torso. Uses Mixamo-canonical bone IDs resolved through
  /// [AvatarBoneMapper] to the avatar's Unreal-style joints.
  static IslAnimationClip neutralPoseClip() {
    return IslAnimationClip(
      id: 'NEUTRAL_RELAXED',
      category: 'default_pose',
      durationMs: 400,
      isWordTranslation: false,
      stages: const [
        [
          IslKeyframeStep(
            bone: 'mixamorigLeftArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -1.25,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.25,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.08,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.08,
            direction: IslStepDirection.negative,
          ),
        ],
      ],
    );
  }

  /// Original technical test pose raising both arms with bent elbows and
  /// articulated finger curl in front of the torso.
  ///
  /// **Not a verified ISL sign.** Used strictly to validate skeletal skinning,
  /// shoulder/sleeve deformation, finger articulation, pause/resume/stop, and
  /// camera framing in the Three.js `0.136.0` renderer.
  static IslAnimationClip technicalTestPoseClip() {
    return IslAnimationClip(
      id: 'TECHNICAL_TEST_POSE',
      category: 'renderer_demo',
      durationMs: 1400,
      isWordTranslation: false,
      stages: const [
        // Stage 1: Position shoulders, elbows, wrists, and slight head tilt.
        // XYZ Euler targets derived from verified Three.js r136 quaternions
        // relative to `neutralPoseClip()`.
        [
          IslKeyframeStep(
            bone: 'mixamorigLeftArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -0.28,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -1.20,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.x,
            targetRadians: 1.2821,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -1.0422,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.8862,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.x,
            targetRadians: 0.3603,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -0.2345,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.0873,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.30,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 1.15,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.x,
            targetRadians: 1.5028,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.9341,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightForeArm',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -1.9690,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.x,
            targetRadians: 0.45,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHand',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.35,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigNeck',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: 0.05,
            direction: IslStepDirection.positive,
          ),
        ],
        // Stage 2: Flex individual finger joints to demonstrate 30-bone hand articulation.
        [
          IslKeyframeStep(
            bone: 'mixamorigRightHandIndex1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.12,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandIndex2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.12,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandIndex3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.12,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandMiddle1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.78,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandMiddle2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.78,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandMiddle3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.78,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandRing1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.92,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandRing2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.92,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandRing3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.92,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandPinky1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.98,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandPinky2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.98,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandPinky3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.98,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -0.35,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: 0.28,
            direction: IslStepDirection.positive,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -0.22,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigRightHandThumb3',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.y,
            targetRadians: -0.15,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHandIndex1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.22,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHandIndex2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.22,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHandMiddle1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.22,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHandMiddle2',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.22,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHandRing1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.22,
            direction: IslStepDirection.negative,
          ),
          IslKeyframeStep(
            bone: 'mixamorigLeftHandPinky1',
            property: IslBoneProperty.rotation,
            axis: IslBoneAxis.z,
            targetRadians: -0.22,
            direction: IslStepDirection.negative,
          ),
        ],
      ],
    );
  }
}
