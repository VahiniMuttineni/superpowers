import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Immutable 3D vector used by [QuaternionRetargeter] for bind-pose axis
/// alignment calculations without requiring WebGL or Three.js.
@immutable
class RetargetVec3 {
  const RetargetVec3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  double get length => math.sqrt(x * x + y * y + z * z);

  RetargetVec3 normalized() {
    final len = length;
    if (len < 1e-12) {
      return const RetargetVec3(0, 0, 0);
    }
    return RetargetVec3(x / len, y / len, z / len);
  }

  double dot(RetargetVec3 other) => x * other.x + y * other.y + z * other.z;

  RetargetVec3 cross(RetargetVec3 other) => RetargetVec3(
    y * other.z - z * other.y,
    z * other.x - x * other.z,
    x * other.y - y * other.x,
  );
}

/// Immutable unit quaternion (`x, y, z, w`) supporting intrinsic XYZ Euler
/// conversion, spherical linear interpolation (`slerp`), and cross-rig
/// bind-direction retargeting.
@immutable
class RetargetQuaternion {
  const RetargetQuaternion(this.x, this.y, this.z, this.w);

  static const RetargetQuaternion identity = RetargetQuaternion(0, 0, 0, 1);

  final double x;
  final double y;
  final double z;
  final double w;

  /// Matches Three.js `Quaternion.setFromEuler(new Euler(rx, ry, rz, 'XYZ'))`.
  factory RetargetQuaternion.fromEulerXyz(double rx, double ry, double rz) {
    final c1 = math.cos(rx / 2);
    final c2 = math.cos(ry / 2);
    final c3 = math.cos(rz / 2);
    final s1 = math.sin(rx / 2);
    final s2 = math.sin(ry / 2);
    final s3 = math.sin(rz / 2);

    return RetargetQuaternion(
      s1 * c2 * c3 + c1 * s2 * s3,
      c1 * s2 * c3 - s1 * c2 * s3,
      c1 * c2 * s3 + s1 * s2 * c3,
      c1 * c2 * c3 - s1 * s2 * s3,
    ).normalized();
  }

  /// Shortest-arc quaternion rotating unit vector [from] onto unit vector [to].
  factory RetargetQuaternion.fromUnitVectors(
    RetargetVec3 from,
    RetargetVec3 to,
  ) {
    final u = from.normalized();
    final v = to.normalized();
    final dot = u.dot(v).clamp(-1.0, 1.0);
    if (dot >= 1.0 - 1e-10) {
      return identity;
    }
    if (dot <= -1.0 + 1e-10) {
      final ortho = u.x.abs() < 0.9
          ? const RetargetVec3(1, 0, 0)
          : const RetargetVec3(0, 1, 0);
      final axis = u.cross(ortho).normalized();
      return RetargetQuaternion(axis.x, axis.y, axis.z, 0.0);
    }
    final c = u.cross(v);
    return RetargetQuaternion(c.x, c.y, c.z, 1.0 + dot).normalized();
  }

  RetargetQuaternion normalized() {
    final len = math.sqrt(x * x + y * y + z * z + w * w);
    if (len < 1e-12) {
      return identity;
    }
    return RetargetQuaternion(x / len, y / len, z / len, w / len);
  }

  RetargetQuaternion get conjugate => RetargetQuaternion(-x, -y, -z, w);

  RetargetQuaternion operator *(RetargetQuaternion other) {
    return RetargetQuaternion(
      w * other.x + x * other.w + y * other.z - z * other.y,
      w * other.y - x * other.z + y * other.w + z * other.x,
      w * other.z + x * other.y - y * other.x + z * other.w,
      w * other.w - x * other.x - y * other.y - z * other.z,
    );
  }

  double dot(RetargetQuaternion other) =>
      x * other.x + y * other.y + z * other.z + w * other.w;

  /// Angular distance between this quaternion and [other] in radians.
  double angleTo(RetargetQuaternion other) {
    final d = dot(other).abs().clamp(0.0, 1.0);
    return 2.0 * math.acos(d);
  }

  /// Spherical linear interpolation along the shortest arc.
  RetargetQuaternion slerp(RetargetQuaternion target, double t) {
    final clamped = t.clamp(0.0, 1.0);
    var bx = target.x;
    var by = target.y;
    var bz = target.z;
    var bw = target.w;
    var cosHalfTheta = x * bx + y * by + z * bz + w * bw;

    if (cosHalfTheta < 0.0) {
      cosHalfTheta = -cosHalfTheta;
      bx = -bx;
      by = -by;
      bz = -bz;
      bw = -bw;
    }

    if (cosHalfTheta > 0.9995) {
      return RetargetQuaternion(
        x + clamped * (bx - x),
        y + clamped * (by - y),
        z + clamped * (bz - z),
        w + clamped * (bw - w),
      ).normalized();
    }

    final halfTheta = math.acos(cosHalfTheta.clamp(-1.0, 1.0));
    final sinHalfTheta = math.sqrt(1.0 - cosHalfTheta * cosHalfTheta);
    final ratioA = math.sin((1.0 - clamped) * halfTheta) / sinHalfTheta;
    final ratioB = math.sin(clamped * halfTheta) / sinHalfTheta;

    return RetargetQuaternion(
      x * ratioA + bx * ratioB,
      y * ratioA + by * ratioB,
      z * ratioA + bz * ratioB,
      w * ratioA + bw * ratioB,
    ).normalized();
  }

  /// Rotates vector [v] by this quaternion.
  RetargetVec3 rotate(RetargetVec3 v) {
    final qv = RetargetQuaternion(v.x, v.y, v.z, 0.0);
    final r = (this * qv) * conjugate;
    return RetargetVec3(r.x, r.y, r.z);
  }

  /// Converts this unit quaternion to intrinsic XYZ Euler angles (radians),
  /// matching Three.js `Euler.setFromRotationMatrix(..., 'XYZ')`.
  ({double x, double y, double z}) toEulerXyz() {
    final xx = x * x;
    final yy = y * y;
    final zz = z * z;
    final xy = x * y;
    final xz = x * z;
    final yz = y * z;
    final wx = w * x;
    final wy = w * y;
    final wz = w * z;

    final m11 = 1.0 - 2.0 * (yy + zz);
    final m12 = 2.0 * (xy - wz);
    final m13 = 2.0 * (xz + wy);
    final m22 = 1.0 - 2.0 * (xx + zz);
    final m23 = 2.0 * (yz - wx);
    final m32 = 2.0 * (yz + wx);
    final m33 = 1.0 - 2.0 * (xx + yy);

    final ry = math.asin(m13.clamp(-1.0, 1.0));
    final double rx;
    final double rz;
    if (m13.abs() < 0.9999999) {
      rx = math.atan2(-m23, m33);
      rz = math.atan2(-m12, m11);
    } else {
      rx = math.atan2(m32, m22);
      rz = 0.0;
    }
    return (x: rx, y: ry, z: rz);
  }
}

/// Bind-pose segment directions measured directly from the reference Mixamo
/// `xbot.glb` rig and SAMANVAYA's CC0 `samanvaya_office_man_cc0.glb` rig.
@immutable
class BoneBindDirectionPair {
  const BoneBindDirectionPair({
    required this.sourceDirection,
    required this.targetDirection,
  });

  final RetargetVec3 sourceDirection;
  final RetargetVec3 targetDirection;

  /// Shortest-arc quaternion mapping the source bone direction onto the target
  /// bone direction in shared world/parent space.
  RetargetQuaternion get alignmentQuaternion =>
      RetargetQuaternion.fromUnitVectors(sourceDirection, targetDirection);

  double get angleDeltaDegrees =>
      alignmentQuaternion.angleTo(RetargetQuaternion.identity) *
      (180.0 / math.pi);
}

/// Quaternion basis-change retargeter for future cross-rig ISL animation
/// imports (e.g., licensed Mixamo-authored clips adapted to the CC0 rig).
///
/// For any bone where the source and target rest segment directions differ
/// (e.g., palm `8.1°`, index `14.1°`, thumb `24.0°` between Mixamo and CC0),
/// applies the similarity transform:
/// `Q_target = Q_align * Q_source * Q_align^-1`
/// so local rotations act around the equivalent anatomical axes instead of
/// blindly copying Euler angles.
abstract final class QuaternionRetargeter {
  static const Map<String, BoneBindDirectionPair> mixamoToOfficeManCc0 = {
    'mixamorigLeftArm': BoneBindDirectionPair(
      sourceDirection: RetargetVec3(1.0, 0.0, 0.0),
      targetDirection: RetargetVec3(1.0, 0.0, 0.0),
    ),
    'mixamorigLeftForeArm': BoneBindDirectionPair(
      sourceDirection: RetargetVec3(1.0, 0.0, 0.0),
      targetDirection: RetargetVec3(1.0, 0.0, 0.0),
    ),
    'mixamorigLeftHand': BoneBindDirectionPair(
      sourceDirection: RetargetVec3(1.0, 0.0, 0.0),
      targetDirection: RetargetVec3(0.99, 0.05, -0.10),
    ),
    'mixamorigLeftHandIndex1': BoneBindDirectionPair(
      sourceDirection: RetargetVec3(1.0, 0.0, 0.0),
      targetDirection: RetargetVec3(0.97, -0.23, 0.05),
    ),
    'mixamorigLeftHandThumb1': BoneBindDirectionPair(
      sourceDirection: RetargetVec3(0.77, -0.45, 0.45),
      targetDirection: RetargetVec3(0.45, -0.64, 0.62),
    ),
    'mixamorigRightArm': BoneBindDirectionPair(
      sourceDirection: RetargetVec3(-1.0, 0.0, 0.0),
      targetDirection: RetargetVec3(-1.0, 0.0, 0.0),
    ),
    'mixamorigRightForeArm': BoneBindDirectionPair(
      sourceDirection: RetargetVec3(-1.0, 0.0, 0.0),
      targetDirection: RetargetVec3(-1.0, 0.0, 0.0),
    ),
    'mixamorigRightHand': BoneBindDirectionPair(
      sourceDirection: RetargetVec3(-1.0, 0.0, 0.0),
      targetDirection: RetargetVec3(-0.99, 0.05, -0.10),
    ),
    'mixamorigRightHandIndex1': BoneBindDirectionPair(
      sourceDirection: RetargetVec3(-1.0, 0.0, 0.0),
      targetDirection: RetargetVec3(-0.97, -0.23, 0.05),
    ),
    'mixamorigRightHandThumb1': BoneBindDirectionPair(
      sourceDirection: RetargetVec3(-0.77, -0.45, 0.45),
      targetDirection: RetargetVec3(-0.45, -0.64, 0.62),
    ),
  };

  /// Retargets a local rotation quaternion authored on a source rig into the
  /// target rig's anatomical frame using [pair]'s bind-direction alignment.
  static RetargetQuaternion retargetQuaternion(
    RetargetQuaternion sourceLocal,
    BoneBindDirectionPair pair,
  ) {
    final align = pair.alignmentQuaternion;
    return (align * sourceLocal * align.conjugate).normalized();
  }

  /// Convenience helper retargeting a Mixamo Euler XYZ local rotation to
  /// `samanvaya_office_man_cc0.glb`'s coordinate frame. Bones with `0°` bind
  /// delta (arms/forearms) pass through unchanged.
  static ({double x, double y, double z}) retargetMixamoEulerToOfficeMan(
    String mixamoBoneName,
    double rx,
    double ry,
    double rz,
  ) {
    final pair = mixamoToOfficeManCc0[mixamoBoneName];
    final sourceQ = RetargetQuaternion.fromEulerXyz(rx, ry, rz);
    if (pair == null) {
      return (x: rx, y: ry, z: rz);
    }
    return retargetQuaternion(sourceQ, pair).toEulerXyz();
  }

  /// Anatomical intrinsic XYZ Euler limits (radians) matching
  /// `gesture_asset_pipeline.py` so Dart validation and offline conversion
  /// enforce identical joint bounds across all 37 CC0 signing bones.
  static ({
    ({double min, double max}) x,
    ({double min, double max}) y,
    ({double min, double max}) z,
  })
  jointLimitsRad(String canonicalBone) {
    if (canonicalBone == 'mixamorigNeck') {
      return (
        x: (min: -0.65, max: 0.65),
        y: (min: -0.95, max: 0.95),
        z: (min: -0.55, max: 0.55),
      );
    }
    if (canonicalBone == 'mixamorigLeftArm') {
      return (
        x: (min: -2.40, max: 2.20),
        y: (min: -1.80, max: 1.80),
        z: (min: -2.80, max: 1.60),
      );
    }
    if (canonicalBone == 'mixamorigRightArm') {
      return (
        x: (min: -2.40, max: 2.20),
        y: (min: -1.80, max: 1.80),
        z: (min: -1.60, max: 2.80),
      );
    }
    if (canonicalBone == 'mixamorigLeftForeArm') {
      return (
        x: (min: -1.00, max: 1.00),
        y: (min: -2.40, max: 2.40),
        z: (min: -0.45, max: 2.55),
      );
    }
    if (canonicalBone == 'mixamorigRightForeArm') {
      return (
        x: (min: -1.00, max: 1.00),
        y: (min: -2.40, max: 2.40),
        z: (min: -2.55, max: 0.45),
      );
    }
    if (canonicalBone == 'mixamorigLeftHand' ||
        canonicalBone == 'mixamorigRightHand') {
      return (
        x: (min: -1.40, max: 1.40),
        y: (min: -1.35, max: 1.35),
        z: (min: -1.35, max: 1.35),
      );
    }
    if (canonicalBone.contains('Thumb1')) {
      return (
        x: (min: -0.95, max: 0.95),
        y: (min: -1.15, max: 1.15),
        z: (min: -1.15, max: 1.15),
      );
    }
    if (canonicalBone.contains('Thumb2') || canonicalBone.contains('Thumb3')) {
      return (
        x: (min: -0.45, max: 0.45),
        y: (min: -1.20, max: 1.20),
        z: (min: -0.95, max: 0.95),
      );
    }
    final isLeft = canonicalBone.contains('LeftHand');
    if (canonicalBone.endsWith('1')) {
      return (
        x: (min: -0.35, max: 0.35),
        y: (min: -0.45, max: 0.45),
        z: isLeft ? (min: -1.75, max: 0.35) : (min: -0.35, max: 1.75),
      );
    }
    if (canonicalBone.endsWith('2')) {
      return (
        x: (min: -0.20, max: 0.20),
        y: (min: -0.20, max: 0.20),
        z: isLeft ? (min: -1.90, max: 0.15) : (min: -0.15, max: 1.90),
      );
    }
    if (canonicalBone.endsWith('3')) {
      return (
        x: (min: -0.15, max: 0.15),
        y: (min: -0.15, max: 0.15),
        z: isLeft ? (min: -1.45, max: 0.15) : (min: -0.15, max: 1.45),
      );
    }
    return (
      x: (min: -math.pi, max: math.pi),
      y: (min: -math.pi, max: math.pi),
      z: (min: -math.pi, max: math.pi),
    );
  }

  /// Clamps a local quaternion to anatomical joint limits for [canonicalBone].
  static RetargetQuaternion clampJointQuaternion(
    String canonicalBone,
    RetargetQuaternion local,
  ) {
    final e = local.toEulerXyz();
    final lim = jointLimitsRad(canonicalBone);
    return RetargetQuaternion.fromEulerXyz(
      e.x.clamp(lim.x.min, lim.x.max),
      e.y.clamp(lim.y.min, lim.y.max),
      e.z.clamp(lim.z.min, lim.z.max),
    );
  }
}
