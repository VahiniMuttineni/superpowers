#!/usr/bin/env python3
"""
SAMANVAYA ISL Gesture Asset Import, Retargeting & Validation Pipeline (v2 / Phase B1)

Converts original, licensed gesture references into `samanvaya.isl_gesture.v2`
JSON assets compatible with `samanvaya_office_man_cc0.glb` (37 canonical
signing bones: neck + shoulders + elbows + wrists/palms + 30 finger joints).

Key Phase B1 capabilities:
- Full orthonormal palm-basis alignment for left/right wrists (captures pitch,
  yaw, and palm-facing roll).
- Full 30-joint finger retargeting using the exact measured rest segment
  directions from `samanvaya_office_man_cc0.glb` (all rest rotations are
  identity `[0, 0, 0, 1]`).
- Hemisphere-safe exponential quaternion SLERP temporal smoothing.
- Anatomical joint-angle constraints preventing hyperextension or impossible
  finger bends.
- Zero fabrication: missing or low-confidence MediaPipe hand landmarks omit
  those bones and are reported explicitly in extraction diagnostics.

Commands:
  inspect-rig   Verify target GLB SHA-256 and all 37 signing bone aliases.
  convert       Import a source JSON (v2_keyframes | mixamo_euler | mediapipe_landmarks)
                and emit a validated v2 asset with compiled runtimeClip.
  validate      Verify an existing v2 gesture asset against all safety gates.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import math
import struct
import sys
from pathlib import Path
from typing import Any

DEFAULT_GLB_PATH = Path(__file__).resolve().parents[2] / "avatar" / "samanvaya_office_man_cc0.glb"
EXPECTED_CC0_SHA256 = "d468fb077ba7f30db5e07c403bc6ae179ef8165d62dcbdadd84ef0b85efddedb"
SCHEMA_VERSION = "samanvaya.isl_gesture.v2"

ALLOWED_SOURCE_TYPES = {
    "original_signer_video",
    "original_blender_authoring",
    "licensed_mocap",
    "pipeline_test_fixture",
}

ALLOWED_CATEGORIES = {
    "alphabet",
    "numbers",
    "greetings",
    "people",
    "everyday",
    "food_and_drink",
    "health_medical",
    "travel_directions",
    "education",
    "emergency",
    "common_phrases",
}

# Exact 37 canonical signing bone -> primary Unreal/MakeHuman alias used by
# samanvaya_office_man_cc0.glb (matching AvatarBoneMapper).
CANONICAL_TO_CC0_ALIAS: dict[str, str] = {
    "mixamorigNeck": "neck_01",
    "mixamorigLeftArm": "upperarm_l",
    "mixamorigLeftForeArm": "lowerarm_l",
    "mixamorigLeftHand": "hand_l",
    "mixamorigLeftHandThumb1": "thumb_01_l",
    "mixamorigLeftHandThumb2": "thumb_02_l",
    "mixamorigLeftHandThumb3": "thumb_03_l",
    "mixamorigLeftHandIndex1": "index_01_l",
    "mixamorigLeftHandIndex2": "index_02_l",
    "mixamorigLeftHandIndex3": "index_03_l",
    "mixamorigLeftHandMiddle1": "middle_01_l",
    "mixamorigLeftHandMiddle2": "middle_02_l",
    "mixamorigLeftHandMiddle3": "middle_03_l",
    "mixamorigLeftHandRing1": "ring_01_l",
    "mixamorigLeftHandRing2": "ring_02_l",
    "mixamorigLeftHandRing3": "ring_03_l",
    "mixamorigLeftHandPinky1": "pinky_01_l",
    "mixamorigLeftHandPinky2": "pinky_02_l",
    "mixamorigLeftHandPinky3": "pinky_03_l",
    "mixamorigRightArm": "upperarm_r",
    "mixamorigRightForeArm": "lowerarm_r",
    "mixamorigRightHand": "hand_r",
    "mixamorigRightHandThumb1": "thumb_01_r",
    "mixamorigRightHandThumb2": "thumb_02_r",
    "mixamorigRightHandThumb3": "thumb_03_r",
    "mixamorigRightHandIndex1": "index_01_r",
    "mixamorigRightHandIndex2": "index_02_r",
    "mixamorigRightHandIndex3": "index_03_r",
    "mixamorigRightHandMiddle1": "middle_01_r",
    "mixamorigRightHandMiddle2": "middle_02_r",
    "mixamorigRightHandMiddle3": "middle_03_r",
    "mixamorigRightHandRing1": "ring_01_r",
    "mixamorigRightHandRing2": "ring_02_r",
    "mixamorigRightHandRing3": "ring_03_r",
    "mixamorigRightHandPinky1": "pinky_01_r",
    "mixamorigRightHandPinky2": "pinky_02_r",
    "mixamorigRightHandPinky3": "pinky_03_r",
}

# Measured Mixamo -> samanvaya_office_man_cc0.glb bind-direction pairs
# (matching QuaternionRetargeter.mixamoToOfficeManCc0).
MIXAMO_TO_CC0_BIND: dict[str, tuple[tuple[float, float, float], tuple[float, float, float]]] = {
    "mixamorigLeftArm": ((1.0, 0.0, 0.0), (1.0, 0.0, 0.0)),
    "mixamorigLeftForeArm": ((1.0, 0.0, 0.0), (1.0, 0.0, 0.0)),
    "mixamorigLeftHand": ((1.0, 0.0, 0.0), (0.99, 0.05, -0.10)),
    "mixamorigLeftHandIndex1": ((1.0, 0.0, 0.0), (0.97, -0.23, 0.05)),
    "mixamorigLeftHandThumb1": ((0.77, -0.45, 0.45), (0.45, -0.64, 0.62)),
    "mixamorigRightArm": ((-1.0, 0.0, 0.0), (-1.0, 0.0, 0.0)),
    "mixamorigRightForeArm": ((-1.0, 0.0, 0.0), (-1.0, 0.0, 0.0)),
    "mixamorigRightHand": ((-1.0, 0.0, 0.0), (-0.99, 0.05, -0.10)),
    "mixamorigRightHandIndex1": ((-1.0, 0.0, 0.0), (-0.97, -0.23, 0.05)),
    "mixamorigRightHandThumb1": ((-0.77, -0.45, 0.45), (-0.45, -0.64, 0.62)),
}

# Exact rest segment directions measured directly from samanvaya_office_man_cc0.glb.
# Terminal distal bones (*3) inherit their parent phalanx direction cleanly.
CC0_REST_DIRECTIONS: dict[str, tuple[float, float, float]] = {
    "mixamorigNeck": (0.0, 0.9493, 0.3143),
    "mixamorigLeftArm": (1.0, 0.0, 0.0),
    "mixamorigLeftForeArm": (1.0, 0.0, 0.0),
    "mixamorigLeftHand": (0.993, 0.054, -0.102),
    "mixamorigLeftHandThumb1": (0.4537, -0.6435, 0.6164),
    "mixamorigLeftHandThumb2": (0.7569, -0.4359, 0.4869),
    "mixamorigLeftHandThumb3": (0.7569, -0.4359, 0.4869),
    "mixamorigLeftHandIndex1": (0.9715, -0.2312, 0.0516),
    "mixamorigLeftHandIndex2": (0.9021, -0.4312, 0.0166),
    "mixamorigLeftHandIndex3": (0.9021, -0.4312, 0.0166),
    "mixamorigLeftHandMiddle1": (0.9260, -0.3088, -0.2173),
    "mixamorigLeftHandMiddle2": (0.9021, -0.4055, -0.1474),
    "mixamorigLeftHandMiddle3": (0.9021, -0.4055, -0.1474),
    "mixamorigLeftHandRing1": (0.8782, -0.2884, -0.3816),
    "mixamorigLeftHandRing2": (0.8787, -0.3780, -0.2916),
    "mixamorigLeftHandRing3": (0.8787, -0.3780, -0.2916),
    "mixamorigLeftHandPinky1": (0.8121, -0.3466, -0.4695),
    "mixamorigLeftHandPinky2": (0.7830, -0.4857, -0.3886),
    "mixamorigLeftHandPinky3": (0.7830, -0.4857, -0.3886),
    "mixamorigRightArm": (-1.0, 0.0, 0.0),
    "mixamorigRightForeArm": (-1.0, 0.0, 0.0),
    "mixamorigRightHand": (-0.993, 0.054, -0.102),
    "mixamorigRightHandThumb1": (-0.4537, -0.6435, 0.6164),
    "mixamorigRightHandThumb2": (-0.7569, -0.4359, 0.4869),
    "mixamorigRightHandThumb3": (-0.7569, -0.4359, 0.4869),
    "mixamorigRightHandIndex1": (-0.9715, -0.2312, 0.0516),
    "mixamorigRightHandIndex2": (-0.9021, -0.4312, 0.0166),
    "mixamorigRightHandIndex3": (-0.9021, -0.4312, 0.0166),
    "mixamorigRightHandMiddle1": (-0.9260, -0.3088, -0.2173),
    "mixamorigRightHandMiddle2": (-0.9021, -0.4055, -0.1474),
    "mixamorigRightHandMiddle3": (-0.9021, -0.4055, -0.1474),
    "mixamorigRightHandRing1": (-0.8782, -0.2884, -0.3816),
    "mixamorigRightHandRing2": (-0.8787, -0.3780, -0.2916),
    "mixamorigRightHandRing3": (-0.8787, -0.3780, -0.2916),
    "mixamorigRightHandPinky1": (-0.8121, -0.3466, -0.4695),
    "mixamorigRightHandPinky2": (-0.7830, -0.4857, -0.3886),
    "mixamorigRightHandPinky3": (-0.7830, -0.4857, -0.3886),
}

# Measured rest palm across-knuckle vectors (pinky_01 -> index_01) in hand local space.
CC0_PALM_ACROSS: dict[str, tuple[float, float, float]] = {
    "Left": (0.0240, 0.0040, 0.0658),
    "Right": (-0.0240, 0.0040, 0.0658),
}

# MediaPipe 21-landmark finger chain definitions: (canonical_suffix, lm_start, lm_end).
FINGER_CHAINS: dict[str, list[tuple[str, int, int]]] = {
    "Thumb": [("Thumb1", 1, 2), ("Thumb2", 2, 3), ("Thumb3", 3, 4)],
    "Index": [("Index1", 5, 6), ("Index2", 6, 7), ("Index3", 7, 8)],
    "Middle": [("Middle1", 9, 10), ("Middle2", 10, 11), ("Middle3", 11, 12)],
    "Ring": [("Ring1", 13, 14), ("Ring2", 14, 15), ("Ring3", 15, 16)],
    "Pinky": [("Pinky1", 17, 18), ("Pinky2", 18, 19), ("Pinky3", 19, 20)],
}

# Anatomical intrinsic XYZ Euler limits (radians) per bone matching the CC0 rig.
# Right finger flexion is +Z; left finger flexion is -Z (verified visually on GLB).
def joint_limits_rad(bone: str) -> tuple[tuple[float, float], tuple[float, float], tuple[float, float]]:
    if bone == "mixamorigNeck":
        return ((-0.65, 0.65), (-0.95, 0.95), (-0.55, 0.55))
    if bone == "mixamorigLeftArm":
        return ((-2.40, 2.20), (-1.80, 1.80), (-2.80, 1.60))
    if bone == "mixamorigRightArm":
        return ((-2.40, 2.20), (-1.80, 1.80), (-1.60, 2.80))
    if bone == "mixamorigLeftForeArm":
        return ((-1.00, 1.00), (-2.40, 2.40), (-0.45, 2.55))
    if bone == "mixamorigRightForeArm":
        return ((-1.00, 1.00), (-2.40, 2.40), (-2.55, 0.45))
    if bone in ("mixamorigLeftHand", "mixamorigRightHand"):
        return ((-1.40, 1.40), (-1.35, 1.35), (-1.35, 1.35))
    if "Thumb1" in bone:
        return ((-0.95, 0.95), (-1.15, 1.15), (-1.15, 1.15))
    if "Thumb2" in bone or "Thumb3" in bone:
        return ((-0.45, 0.45), (-1.20, 1.20), (-0.95, 0.95))
    is_left = "LeftHand" in bone
    if bone.endswith("1"):
        return ((-0.35, 0.35), (-0.45, 0.45), (-1.75, 0.35) if is_left else (-0.35, 1.75))
    if bone.endswith("2"):
        return ((-0.20, 0.20), (-0.20, 0.20), (-1.90, 0.15) if is_left else (-0.15, 1.90))
    if bone.endswith("3"):
        return ((-0.15, 0.15), (-0.15, 0.15), (-1.45, 0.15) if is_left else (-0.15, 1.45))
    return ((-math.pi, math.pi), (-math.pi, math.pi), (-math.pi, math.pi))


Vec3 = tuple[float, float, float]
Quat = tuple[float, float, float, float]


def v_norm(v: Vec3) -> Vec3:
    length = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    if length < 1e-12:
        return (0.0, 0.0, 0.0)
    return (v[0] / length, v[1] / length, v[2] / length)


def v_len(v: Vec3) -> float:
    return math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])


def v_sub_pts(a: dict[str, Any], b: dict[str, Any]) -> Vec3:
    return (float(b["x"]) - float(a["x"]), float(b["y"]) - float(a["y"]), float(b["z"]) - float(a["z"]))


def v_dot(a: Vec3, b: Vec3) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_cross(a: Vec3, b: Vec3) -> Vec3:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def q_norm(q: Quat) -> Quat:
    length = math.sqrt(q[0] * q[0] + q[1] * q[1] + q[2] * q[2] + q[3] * q[3])
    if length < 1e-12:
        return (0.0, 0.0, 0.0, 1.0)
    return (q[0] / length, q[1] / length, q[2] / length, q[3] / length)


def q_conj(q: Quat) -> Quat:
    return (-q[0], -q[1], -q[2], q[3])


def q_mul(a: Quat, b: Quat) -> Quat:
    return (
        a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1],
        a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
        a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3],
        a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2],
    )


def q_rotate(q: Quat, v: Vec3) -> Vec3:
    qv = (v[0], v[1], v[2], 0.0)
    r = q_mul(q_mul(q, qv), q_conj(q))
    return (r[0], r[1], r[2])


def q_angle_to(a: Quat, b: Quat) -> float:
    dot = abs(a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3])
    return 2.0 * math.acos(max(-1.0, min(1.0, dot)))


def q_slerp(a: Quat, b: Quat, t: float) -> Quat:
    tc = max(0.0, min(1.0, t))
    ax, ay, az, aw = q_norm(a)
    bx, by, bz, bw = q_norm(b)
    cos_ht = ax * bx + ay * by + az * bz + aw * bw
    if cos_ht < 0.0:
        cos_ht = -cos_ht
        bx, by, bz, bw = -bx, -by, -bz, -bw
    if cos_ht > 0.9995:
        return q_norm((
            ax + tc * (bx - ax),
            ay + tc * (by - ay),
            az + tc * (bz - az),
            aw + tc * (bw - aw),
        ))
    ht = math.acos(max(-1.0, min(1.0, cos_ht)))
    sin_ht = math.sqrt(1.0 - cos_ht * cos_ht)
    ra = math.sin((1.0 - tc) * ht) / sin_ht
    rb = math.sin(tc * ht) / sin_ht
    return q_norm((ax * ra + bx * rb, ay * ra + by * rb, az * ra + bz * rb, aw * ra + bw * rb))


def q_from_euler_xyz(rx: float, ry: float, rz: float) -> Quat:
    c1, c2, c3 = math.cos(rx / 2), math.cos(ry / 2), math.cos(rz / 2)
    s1, s2, s3 = math.sin(rx / 2), math.sin(ry / 2), math.sin(rz / 2)
    return q_norm((
        s1 * c2 * c3 + c1 * s2 * s3,
        c1 * s2 * c3 - s1 * c2 * s3,
        c1 * c2 * s3 + s1 * s2 * c3,
        c1 * c2 * c3 - s1 * s2 * s3,
    ))


def q_to_euler_xyz(q: Quat) -> Vec3:
    x, y, z, w = q_norm(q)
    xx, yy, zz = x * x, y * y, z * z
    xy, xz, yz = x * y, x * z, y * z
    wx, wy, wz = w * x, w * y, w * z
    m11 = 1.0 - 2.0 * (yy + zz)
    m12 = 2.0 * (xy - wz)
    m13 = 2.0 * (xz + wy)
    m22 = 1.0 - 2.0 * (xx + zz)
    m23 = 2.0 * (yz - wx)
    m32 = 2.0 * (yz + wx)
    m33 = 1.0 - 2.0 * (xx + yy)
    ry = math.asin(max(-1.0, min(1.0, m13)))
    if abs(m13) < 0.9999999:
        rx = math.atan2(-m23, m33)
        rz = math.atan2(-m12, m11)
    else:
        rx = math.atan2(m32, m22)
        rz = 0.0
    return (rx, ry, rz)


def q_from_unit_vectors(src: Vec3, dst: Vec3) -> Quat:
    u = v_norm(src)
    v = v_norm(dst)
    if v_len(u) < 1e-6 or v_len(v) < 1e-6:
        return (0.0, 0.0, 0.0, 1.0)
    d = max(-1.0, min(1.0, v_dot(u, v)))
    if d >= 1.0 - 1e-10:
        return (0.0, 0.0, 0.0, 1.0)
    if d <= -1.0 + 1e-10:
        ortho = (1.0, 0.0, 0.0) if abs(u[0]) < 0.9 else (0.0, 1.0, 0.0)
        axis = v_norm(v_cross(u, ortho))
        return (axis[0], axis[1], axis[2], 0.0)
    c = v_cross(u, v)
    return q_norm((c[0], c[1], c[2], 1.0 + d))


def mat3_from_basis(fwd: Vec3, across: Vec3, side: str) -> list[list[float]]:
    """Builds a right-handed 3x3 orthonormal basis `[x_col, y_col, z_col]`."""
    f = v_norm(fwd)
    # Gram-Schmidt orthogonalize across (pinky -> index) against fwd.
    proj = v_dot(across, f)
    a_orth = v_norm((across[0] - proj * f[0], across[1] - proj * f[1], across[2] - proj * f[2]))
    if v_len(f) < 1e-6 or v_len(a_orth) < 1e-6:
        return [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
    # Consistent palm normal (`up_palm`) pointing out the back of the hand (+Y in rest T-pose).
    if side == "Left":
        x_col = f
        z_col = a_orth
        y_col = v_norm(v_cross(z_col, x_col))
    else:
        x_col = (-f[0], -f[1], -f[2])
        z_col = a_orth
        y_col = v_norm(v_cross(z_col, x_col))
    return [
        [x_col[0], y_col[0], z_col[0]],
        [x_col[1], y_col[1], z_col[1]],
        [x_col[2], y_col[2], z_col[2]],
    ]


def mat3_mul_transpose_right(a: list[list[float]], b: list[list[float]]) -> list[list[float]]:
    return [
        [sum(a[i][k] * b[j][k] for k in range(3)) for j in range(3)]
        for i in range(3)
    ]


def q_from_mat3(m: list[list[float]]) -> Quat:
    trace = m[0][0] + m[1][1] + m[2][2]
    if trace > 0.0:
        s = 0.5 / math.sqrt(trace + 1.0)
        return q_norm(((m[2][1] - m[1][2]) * s, (m[0][2] - m[2][0]) * s, (m[1][0] - m[0][1]) * s, 0.25 / s))
    if m[0][0] > m[1][1] and m[0][0] > m[2][2]:
        s = 2.0 * math.sqrt(1.0 + m[0][0] - m[1][1] - m[2][2])
        return q_norm((0.25 * s, (m[0][1] + m[1][0]) / s, (m[0][2] + m[2][0]) / s, (m[2][1] - m[1][2]) / s))
    if m[1][1] > m[2][2]:
        s = 2.0 * math.sqrt(1.0 + m[1][1] - m[0][0] - m[2][2])
        return q_norm(((m[0][1] + m[1][0]) / s, 0.25 * s, (m[1][2] + m[2][1]) / s, (m[0][2] - m[2][0]) / s))
    s = 2.0 * math.sqrt(1.0 + m[2][2] - m[0][0] - m[1][1])
    return q_norm(((m[0][2] + m[2][0]) / s, (m[1][2] + m[2][1]) / s, 0.25 * s, (m[1][0] - m[0][1]) / s))


def q_from_palm_landmarks(side: str, hand_lms: dict[int, dict[str, Any]]) -> Quat | None:
    if not all(idx in hand_lms for idx in (0, 5, 9, 17)):
        return None
    fwd_obs = v_sub_pts(hand_lms[0], hand_lms[9])
    across_obs = v_sub_pts(hand_lms[17], hand_lms[5])
    if v_len(fwd_obs) < 1e-6 or v_len(across_obs) < 1e-6:
        return None
    b_rest = mat3_from_basis(CC0_REST_DIRECTIONS[f"mixamorig{side}Hand"], CC0_PALM_ACROSS[side], side)
    b_obs = mat3_from_basis(fwd_obs, across_obs, side)
    return q_from_mat3(mat3_mul_transpose_right(b_obs, b_rest))


def clamp_joint_quaternion(bone: str, q_local: Quat) -> tuple[Quat, bool]:
    rx, ry, rz = q_to_euler_xyz(q_local)
    (xmin, xmax), (ymin, ymax), (zmin, zmax) = joint_limits_rad(bone)
    cx = max(xmin, min(xmax, rx))
    cy = max(ymin, min(ymax, ry))
    cz = max(zmin, min(zmax, rz))
    clamped = (abs(cx - rx) > 1e-4) or (abs(cy - ry) > 1e-4) or (abs(cz - rz) > 1e-4)
    return (q_from_euler_xyz(cx, cy, cz), clamped)


def q_round(q: Quat) -> list[float]:
    return [round(c, 6) for c in q_norm(q)]


def read_glb_info(glb_path: Path) -> tuple[str, set[str]]:
    raw = glb_path.read_bytes()
    sha256 = hashlib.sha256(raw).hexdigest()
    json_len = struct.unpack_from("<I", raw, 12)[0]
    gltf = json.loads(raw[20 : 20 + json_len].decode("utf-8"))
    nodes = {n["name"] for n in gltf.get("nodes", []) if isinstance(n.get("name"), str)}
    return sha256, nodes


def verify_provenance(prov: dict[str, Any]) -> list[str]:
    errors: list[str] = []
    source_type = str(prov.get("sourceType", "")).strip().lower()
    if source_type not in ALLOWED_SOURCE_TYPES:
        errors.append(
            f"Disallowed provenance.sourceType={source_type!r}. "
            f"Allowed: {sorted(ALLOWED_SOURCE_TYPES)}. "
            "Sign-Kit and redistributed Mixamo assets are strictly rejected."
        )
    license_text = str(prov.get("license", "")).strip()
    if not license_text:
        errors.append("Missing provenance.license.")
    else:
        lower = license_text.lower()
        if not any(tag in lower for tag in ("cc0", "cc-by", "cc by", "mit", "apache", "original project", "internal test")):
            errors.append(f"Unrecognized or non-permissive license: {license_text!r}.")
    if not str(prov.get("creator", "")).strip():
        errors.append("Missing provenance.creator.")
    if not str(prov.get("attribution", "")).strip():
        errors.append("Missing provenance.attribution.")
    if source_type == "original_signer_video" and prov.get("consentConfirmed") is not True:
        errors.append(
            "original_signer_video requires provenance.consentConfirmed=true "
            "before conversion."
        )
    return errors


def retarget_mixamo_quat(bone: str, q_src: Quat) -> Quat:
    pair = MIXAMO_TO_CC0_BIND.get(bone)
    if pair is None:
        return q_norm(q_src)
    q_align = q_from_unit_vectors(pair[0], pair[1])
    return q_norm(q_mul(q_mul(q_align, q_src), q_conj(q_align)))


def _parse_hand_landmarks(raw_hand: Any, min_confidence: float) -> dict[int, dict[str, Any]]:
    """Accepts either a 21-item list or a {'0': {...}, ...} dict; drops low-confidence points."""
    out: dict[int, dict[str, Any]] = {}
    if isinstance(raw_hand, list):
        items = enumerate(raw_hand)
    elif isinstance(raw_hand, dict):
        items = ((int(k), v) for k, v in raw_hand.items() if str(k).isdigit())
    else:
        return out
    for idx, pt in items:
        if not isinstance(pt, dict) or not all(k in pt for k in ("x", "y", "z")):
            continue
        conf = pt.get("visibility", pt.get("confidence", 1.0))
        if conf is not None and float(conf) < min_confidence:
            continue
        out[idx] = pt
    return out


# Baseline-calibrated upright neutral gaze pitch matching NEUTRAL_SIGNING_READY.
NEUTRAL_NECK_PITCH_RAD = 0.04


def neutral_signing_ready_quats() -> dict[str, Quat]:
    """Local quaternions matching HumanoidAvatarAssets.neutralPoseClip()."""
    quats: dict[str, Quat] = {bone: (0.0, 0.0, 0.0, 1.0) for bone in CANONICAL_TO_CC0_ALIAS}
    quats["mixamorigNeck"] = q_from_euler_xyz(0.08, 0.0, 0.0)
    quats["mixamorigLeftArm"] = q_from_euler_xyz(0.0, -0.15, -1.18)
    quats["mixamorigLeftForeArm"] = q_from_euler_xyz(0.0, -1.50, -0.35)
    quats["mixamorigLeftHandIndex1"] = q_from_euler_xyz(0.0, 0.0, -0.12)
    quats["mixamorigLeftHandMiddle1"] = q_from_euler_xyz(0.0, 0.0, -0.14)
    quats["mixamorigLeftHandRing1"] = q_from_euler_xyz(0.0, 0.0, -0.16)
    quats["mixamorigLeftHandPinky1"] = q_from_euler_xyz(0.0, 0.0, -0.18)
    quats["mixamorigRightArm"] = q_from_euler_xyz(0.0, 0.15, 1.18)
    quats["mixamorigRightForeArm"] = q_from_euler_xyz(0.0, 1.50, 0.35)
    quats["mixamorigRightHandIndex1"] = q_from_euler_xyz(0.0, 0.0, 0.12)
    quats["mixamorigRightHandMiddle1"] = q_from_euler_xyz(0.0, 0.0, 0.14)
    quats["mixamorigRightHandRing1"] = q_from_euler_xyz(0.0, 0.0, 0.16)
    quats["mixamorigRightHandPinky1"] = q_from_euler_xyz(0.0, 0.0, 0.18)
    return quats


def _segment_bend_angle(parent_dir: Vec3, child_dir: Vec3) -> float:
    u = v_norm(parent_dir)
    v = v_norm(child_dir)
    if v_len(u) < 1e-6 or v_len(v) < 1e-6:
        return 0.0
    return math.acos(max(-1.0, min(1.0, v_dot(u, v))))


def convert_mediapipe_frames(
    frames: list[dict[str, Any]],
    min_confidence: float = 0.5,
    apply_constraints: bool = True,
) -> tuple[list[dict[str, Any]], dict[str, Any]]:
    """
    Converts MediaPipe Pose + 21-landmark Left/Right Hands (world Y-up, facing +Z)
    into local quaternions for all available signing bones among the 37 CC0 bones.

    Refinements:
    - Neck uses ear midpoint (`mid_shoulder -> mid_ear`) relative to the frame-0
      upright baseline to eliminate MediaPipe nose-protrusion downward pitch bias.
    - Non-thumb PIP (`*2`) and DIP (`*3`) finger joints use pure anatomical
      1-DOF hinge flexion (`+Z` Right, `-Z` Left) measured directly from the 3D
      phalanx bend angle minus the CC0 rest curvature, eliminating noisy X/Y
      twist clamping on distal phalanges.
    - Zero fabrication rule: missing or low-confidence hands/fingers omit those
      bones instead of filling synthetic poses.
    """
    out_keyframes: list[dict[str, Any]] = []
    clamped_count = 0
    missing_hand_frames: dict[str, int] = {"left_hand": 0, "right_hand": 0}
    extracted_bones: set[str] = set()
    ident: Quat = (0.0, 0.0, 0.0, 1.0)
    neck_baseline_dir: Vec3 | None = None
    neck_mode = "none"

    for frame in frames:
        pose = frame.get("pose") or {}
        bones: dict[str, dict[str, Any]] = {}

        def emit_bone(canonical: str, local_q: Quat) -> Quat:
            nonlocal clamped_count
            final_q = local_q
            if apply_constraints:
                final_q, was_clamped = clamp_joint_quaternion(canonical, local_q)
                if was_clamped:
                    clamped_count += 1
            bones[canonical] = {"rotationQuat": q_round(final_q)}
            extracted_bones.add(canonical)
            return final_q

        def add_segment(canonical: str, parent_world_q: Quat, a_pt: dict[str, Any] | None, b_pt: dict[str, Any] | None) -> Quat:
            if a_pt is None or b_pt is None:
                return parent_world_q
            world_dir = v_norm(v_sub_pts(a_pt, b_pt))
            if v_len(world_dir) < 1e-6:
                return parent_world_q
            local_dir = q_rotate(q_conj(parent_world_q), world_dir)
            local_q = q_from_unit_vectors(CC0_REST_DIRECTIONS[canonical], local_dir)
            clamped_local = emit_bone(canonical, local_q)
            return q_norm(q_mul(parent_world_q, clamped_local))

        # Neck segment: prefer ear midpoint baseline delta (zero nose-protrusion bias).
        if all(k in pose for k in ("left_shoulder", "right_shoulder", "left_ear", "right_ear")):
            mid_sh = {
                "x": (float(pose["left_shoulder"]["x"]) + float(pose["right_shoulder"]["x"])) * 0.5,
                "y": (float(pose["left_shoulder"]["y"]) + float(pose["right_shoulder"]["y"])) * 0.5,
                "z": (float(pose["left_shoulder"]["z"]) + float(pose["right_shoulder"]["z"])) * 0.5,
            }
            mid_ear = {
                "x": (float(pose["left_ear"]["x"]) + float(pose["right_ear"]["x"])) * 0.5,
                "y": (float(pose["left_ear"]["y"]) + float(pose["right_ear"]["y"])) * 0.5,
                "z": (float(pose["left_ear"]["z"]) + float(pose["right_ear"]["z"])) * 0.5,
            }
            obs_neck_dir = v_norm(v_sub_pts(mid_sh, mid_ear))
            if v_len(obs_neck_dir) > 1e-6:
                if neck_baseline_dir is None:
                    neck_baseline_dir = obs_neck_dir
                neck_mode = "ear_midpoint_baseline_delta"
                q_delta = q_from_unit_vectors(neck_baseline_dir, obs_neck_dir)
                q_neutral_neck = q_from_euler_xyz(NEUTRAL_NECK_PITCH_RAD, 0.0, 0.0)
                emit_bone("mixamorigNeck", q_norm(q_mul(q_neutral_neck, q_delta)))
        elif all(k in pose for k in ("left_shoulder", "right_shoulder", "nose")):
            neck_mode = "nose_fallback"
            mid_sh = {
                "x": (float(pose["left_shoulder"]["x"]) + float(pose["right_shoulder"]["x"])) * 0.5,
                "y": (float(pose["left_shoulder"]["y"]) + float(pose["right_shoulder"]["y"])) * 0.5,
                "z": (float(pose["left_shoulder"]["z"]) + float(pose["right_shoulder"]["z"])) * 0.5,
            }
            add_segment("mixamorigNeck", ident, mid_sh, pose["nose"])

        # Arms & forearms.
        q_l_arm = add_segment("mixamorigLeftArm", ident, pose.get("left_shoulder"), pose.get("left_elbow"))
        q_l_fore = add_segment("mixamorigLeftForeArm", q_l_arm, pose.get("left_elbow"), pose.get("left_wrist"))
        q_r_arm = add_segment("mixamorigRightArm", ident, pose.get("right_shoulder"), pose.get("right_elbow"))
        q_r_fore = add_segment("mixamorigRightForeArm", q_r_arm, pose.get("right_elbow"), pose.get("right_wrist"))

        # Wrists/palms + 15 finger joints per side (only when landmarks exist!).
        for side, raw_key, parent_fore_q in (
            ("Left", "left_hand", q_l_fore),
            ("Right", "right_hand", q_r_fore),
        ):
            hand_lms = _parse_hand_landmarks(frame.get(raw_key), min_confidence)
            if not hand_lms:
                missing_hand_frames[raw_key] += 1
                continue

            palm_world_q = q_from_palm_landmarks(side, hand_lms)
            if palm_world_q is not None:
                hand_local = q_norm(q_mul(q_conj(parent_fore_q), palm_world_q))
                hand_local_clamped = emit_bone(f"mixamorig{side}Hand", hand_local)
                q_hand_world = q_norm(q_mul(parent_fore_q, hand_local_clamped))
            else:
                q_hand_world = parent_fore_q

            flex_sign = -1.0 if side == "Left" else 1.0
            for finger_name, chain in FINGER_CHAINS.items():
                parent_q = q_hand_world
                prev_obs_dir: Vec3 | None = None
                prev_canonical: str | None = None
                for suffix, lm_a, lm_b in chain:
                    if lm_a not in hand_lms or lm_b not in hand_lms:
                        # Do not fabricate missing downstream phalanges.
                        break
                    canonical = f"mixamorig{side}Hand{suffix}"
                    obs_dir = v_norm(v_sub_pts(hand_lms[lm_a], hand_lms[lm_b]))
                    if (
                        finger_name != "Thumb"
                        and (suffix.endswith("2") or suffix.endswith("3"))
                        and prev_obs_dir is not None
                        and prev_canonical is not None
                    ):
                        # Pure 1-DOF anatomical hinge flexion for PIP/DIP joints.
                        obs_bend = _segment_bend_angle(prev_obs_dir, obs_dir)
                        rest_bend = _segment_bend_angle(
                            CC0_REST_DIRECTIONS[prev_canonical],
                            CC0_REST_DIRECTIONS[canonical],
                        )
                        max_bend = 1.83 if suffix.endswith("2") else 1.40
                        hinge_rad = max(0.0, min(max_bend, obs_bend - rest_bend))
                        hinge_q = q_from_euler_xyz(0.0, 0.0, flex_sign * hinge_rad)
                        clamped_local = emit_bone(canonical, hinge_q)
                        parent_q = q_norm(q_mul(parent_q, clamped_local))
                    else:
                        parent_q = add_segment(canonical, parent_q, hand_lms[lm_a], hand_lms[lm_b])
                    prev_obs_dir = obs_dir
                    prev_canonical = canonical

        if bones:
            out_keyframes.append({
                "timeMs": int(frame["timeMs"]),
                "label": frame.get("label", ""),
                "easing": frame.get("easing", "smoothstep"),
                "bones": bones,
            })

    diagnostics = {
        "inputFrames": len(frames),
        "outputKeyframes": len(out_keyframes),
        "extractedBoneCount": len(extracted_bones),
        "clampedJointCount": clamped_count,
        "missingHandFrames": missing_hand_frames,
        "neckMode": neck_mode,
    }
    return out_keyframes, diagnostics


def smooth_keyframes(keyframes: list[dict[str, Any]], alpha: float = 0.65) -> list[dict[str, Any]]:
    """Applies hemisphere-safe exponential quaternion SLERP smoothing per bone."""
    clamped_alpha = max(0.05, min(1.0, float(alpha)))
    if clamped_alpha >= 0.999 or len(keyframes) <= 1:
        return keyframes
    prev_q: dict[str, Quat] = {}
    smoothed: list[dict[str, Any]] = []
    for kf in keyframes:
        new_bones: dict[str, dict[str, Any]] = {}
        for bone, xform in kf["bones"].items():
            q_raw = q_norm(tuple(float(v) for v in xform["rotationQuat"]))
            q_out = q_slerp(prev_q[bone], q_raw, clamped_alpha) if bone in prev_q else q_raw
            prev_q[bone] = q_out
            new_bones[bone] = {"rotationQuat": q_round(q_out)}
        smoothed.append({**kf, "bones": new_bones})
    return smoothed


def compile_keyframes(
    source_mode: str,
    raw_frames: list[dict[str, Any]],
    smoothing_alpha: float = 1.0,
    min_confidence: float = 0.5,
    apply_constraints: bool = True,
    return_to_neutral: bool = False,
    transition_out_ms: int = 450,
) -> tuple[list[dict[str, Any]], list[dict[str, Any]], list[int], float, dict[str, Any]]:
    """Returns (v2_keyframes, runtime_stages, stage_durations_ms, max_angle_delta_rad, diagnostics)."""
    clamped_count = 0
    if source_mode == "mediapipe_landmarks":
        kf_list, diagnostics = convert_mediapipe_frames(
            raw_frames,
            min_confidence=min_confidence,
            apply_constraints=apply_constraints,
        )
    else:
        kf_list = []
        for frame in raw_frames:
            bones_out: dict[str, dict[str, Any]] = {}
            for raw_bone, xform in (frame.get("bones") or {}).items():
                bone = raw_bone.replace(":", "").strip()
                if "rotationQuat" in xform:
                    q_vals = xform["rotationQuat"]
                    q_src = q_norm((float(q_vals[0]), float(q_vals[1]), float(q_vals[2]), float(q_vals[3])))
                elif "rotationEulerXyz" in xform:
                    rx, ry, rz = (float(v) for v in xform["rotationEulerXyz"])
                    q_src = q_from_euler_xyz(rx, ry, rz)
                else:
                    raise ValueError(f"Bone {bone!r} missing rotationQuat or rotationEulerXyz.")
                q_final = retarget_mixamo_quat(bone, q_src) if source_mode == "mixamo_euler" else q_src
                if apply_constraints:
                    q_final, was_clamped = clamp_joint_quaternion(bone, q_final)
                    if was_clamped:
                        clamped_count += 1
                bones_out[bone] = {"rotationQuat": q_round(q_final)}
            if bones_out:
                kf_list.append({
                    "timeMs": int(frame["timeMs"]),
                    "label": frame.get("label", ""),
                    "easing": frame.get("easing", "smoothstep"),
                    "bones": bones_out,
                })
        diagnostics = {
            "inputFrames": len(raw_frames),
            "outputKeyframes": len(kf_list),
            "clampedJointCount": clamped_count,
            "missingHandFrames": {"left_hand": 0, "right_hand": 0},
        }

    if not kf_list:
        raise ValueError("Source produced zero usable keyframes.")

    kf_list.sort(key=lambda k: k["timeMs"])
    kf_list = smooth_keyframes(kf_list, alpha=smoothing_alpha)
    diagnostics["smoothingAlpha"] = round(max(0.05, min(1.0, float(smoothing_alpha))), 4)

    if return_to_neutral:
        neutral_map = neutral_signing_ready_quats()
        used = sorted({bone for kf in kf_list for bone in kf["bones"].keys()})
        last_time = int(kf_list[-1]["timeMs"])
        kf_list.append({
            "timeMs": last_time + max(220, int(transition_out_ms)),
            "label": "return_to_neutral_signing_ready",
            "easing": "smoothstep",
            "bones": {b: {"rotationQuat": q_round(neutral_map[b])} for b in used if b in neutral_map},
        })
        diagnostics["returnedToNeutral"] = True
    else:
        diagnostics["returnedToNeutral"] = False

    prev_time = 0
    prev_bone_q: dict[str, Quat] = {}
    runtime_stages: list[list[dict[str, Any]]] = []
    stage_durations_ms: list[int] = []
    max_delta = 0.0

    for kf in kf_list:
        dur = max(120, int(kf["timeMs"]) - prev_time)
        prev_time = max(prev_time, int(kf["timeMs"]))
        stage_durations_ms.append(dur)

        stage_ops: list[dict[str, Any]] = []
        for bone, xform in kf["bones"].items():
            q_list = xform["rotationQuat"]
            q_cur = (float(q_list[0]), float(q_list[1]), float(q_list[2]), float(q_list[3]))
            prev_q = prev_bone_q.get(bone, (0.0, 0.0, 0.0, 1.0))
            delta = q_angle_to(prev_q, q_cur)
            if delta > max_delta:
                max_delta = delta
            prev_bone_q[bone] = q_cur
            stage_ops.append({
                "bone": bone,
                "property": "rotation",
                "axis": "z",
                "targetRadians": 0.0,
                "direction": "+",
                "targetQuat": q_list,
            })
        runtime_stages.append(stage_ops)

    return kf_list, runtime_stages, stage_durations_ms, round(max_delta, 4), diagnostics


def validate_asset_doc(doc: dict[str, Any], glb_path: Path) -> list[str]:
    errors: list[str] = []
    if doc.get("schemaVersion") != SCHEMA_VERSION:
        errors.append(f"schemaVersion must be {SCHEMA_VERSION!r}.")
    for key in ("gestureId", "gloss", "category", "triggers", "rig", "timing", "keyframes", "provenance", "signerValidation", "runtimeClip"):
        if key not in doc:
            errors.append(f"Missing required field {key!r}.")
    if doc.get("category") not in ALLOWED_CATEGORIES:
        errors.append(f"Invalid category {doc.get('category')!r}.")

    errors.extend(verify_provenance(doc.get("provenance") or {}))

    sha256, glb_nodes = read_glb_info(glb_path)
    rig = doc.get("rig") or {}
    if rig.get("sha256") != sha256:
        errors.append(f"rig.sha256 mismatch: asset={rig.get('sha256')} disk={sha256}.")

    for bone in (rig.get("requiredBones") or []):
        alias = CANONICAL_TO_CC0_ALIAS.get(bone)
        if alias is None or alias not in glb_nodes:
            errors.append(f"Bone {bone!r} does not resolve in {glb_path.name}.")

    if not (doc.get("keyframes") or []):
        errors.append("Asset contains zero keyframes.")

    clip = doc.get("runtimeClip") or {}
    stages = clip.get("stages") or []
    if not stages:
        errors.append("runtimeClip.stages is empty.")
    durations = clip.get("stageDurationsMs")
    if durations is not None and len(durations) != len(stages):
        errors.append("runtimeClip.stageDurationsMs length must match runtimeClip.stages.")

    prev_q: dict[str, Quat] = {}
    max_delta = 0.0
    for stage in stages:
        for op in stage:
            bone = op.get("bone", "")
            if "targetQuat" in op and isinstance(op["targetQuat"], list) and len(op["targetQuat"]) == 4:
                q_cur = q_norm(tuple(float(v) for v in op["targetQuat"]))
                d = q_angle_to(prev_q.get(bone, (0.0, 0.0, 0.0, 1.0)), q_cur)
                max_delta = max(max_delta, d)
                prev_q[bone] = q_cur
    if max_delta < 0.05:
        errors.append(f"Motion check failed (clip_no_motion guard): maxAngleDeltaRad={max_delta:.4f} < 0.05.")

    sv = doc.get("signerValidation") or {}
    if sv.get("status") == "signer_validated":
        if not str(sv.get("reviewerName") or "").strip() or not str(sv.get("validatedAt") or "").strip():
            errors.append("signer_validated requires reviewerName and validatedAt.")
        if (doc.get("provenance") or {}).get("sourceType") == "pipeline_test_fixture":
            errors.append("pipeline_test_fixture cannot be marked signer_validated.")

    return errors


def cmd_inspect_rig(args: argparse.Namespace) -> int:
    glb_path = Path(args.glb)
    sha256, nodes = read_glb_info(glb_path)
    missing = {c: a for c, a in CANONICAL_TO_CC0_ALIAS.items() if a not in nodes}
    finger_bones = [b for b in CANONICAL_TO_CC0_ALIAS if "Hand" in b and b not in ("mixamorigLeftHand", "mixamorigRightHand")]
    print(json.dumps({
        "glbPath": str(glb_path),
        "sha256": sha256,
        "matchesExpectedCc0Sha256": sha256 == EXPECTED_CC0_SHA256,
        "totalSigningBones": len(CANONICAL_TO_CC0_ALIAS),
        "fingerBoneCount": len(finger_bones),
        "mappedBones": len(CANONICAL_TO_CC0_ALIAS) - len(missing),
        "missingAliases": missing,
    }, indent=2))
    return 0 if not missing and sha256 == EXPECTED_CC0_SHA256 else 1


def cmd_convert(args: argparse.Namespace) -> int:
    src_path = Path(args.input)
    glb_path = Path(args.glb)
    out_path = Path(args.output)
    src = json.loads(src_path.read_text(encoding="utf-8"))

    prov_errors = verify_provenance(src.get("provenance") or {})
    if prov_errors:
        print(json.dumps({"ok": False, "errors": prov_errors}, indent=2), file=sys.stderr)
        return 1

    source_mode = str(src.get("inputMode", "v2_keyframes")).strip()
    smoothing_alpha = float(args.smoothing if args.smoothing is not None else src.get("smoothingAlpha", 1.0))
    raw_frames = src.get("keyframes") or src.get("frames") or []
    kf_list, runtime_stages, stage_durations_ms, max_delta, diagnostics = compile_keyframes(
        source_mode,
        raw_frames,
        smoothing_alpha=smoothing_alpha,
        min_confidence=float(args.min_confidence),
        apply_constraints=not args.no_constraints,
        return_to_neutral=bool(args.return_to_neutral or src.get("returnToNeutral", False)),
        transition_out_ms=int(src.get("transitionOutMs", 450)),
    )
    if max_delta < 0.05:
        print(json.dumps({
            "ok": False,
            "errors": [f"Motion check failed: maxAngleDeltaRad={max_delta} < 0.05."],
        }, indent=2), file=sys.stderr)
        return 1

    sha256, glb_nodes = read_glb_info(glb_path)
    used_bones = sorted({bone for kf in kf_list for bone in kf["bones"].keys()})
    resolved_aliases: dict[str, str] = {}
    unmapped: list[str] = []
    for bone in used_bones:
        alias = CANONICAL_TO_CC0_ALIAS.get(bone)
        if alias and alias in glb_nodes:
            resolved_aliases[bone] = alias
        else:
            unmapped.append(bone)
    if unmapped:
        print(json.dumps({"ok": False, "errors": [f"Unmapped bones in target GLB: {unmapped}"]}, indent=2), file=sys.stderr)
        return 1

    # Always force pending_review unless an explicit signer validation record is provided.
    signer_validation: dict[str, Any] = {
        "status": "pending_review",
        "reviewerName": None,
        "reviewerRole": None,
        "validatedAt": None,
        "dialectNotes": None,
        "evidenceNotes": "Converted by gesture_asset_pipeline.py; awaiting independent fluent ISL signer review.",
    }
    if args.validation_record:
        signer_validation = json.loads(Path(args.validation_record).read_text(encoding="utf-8"))

    total_duration_ms = sum(stage_durations_ms)
    asset_doc = {
        "schemaVersion": SCHEMA_VERSION,
        "gestureId": src["gestureId"],
        "gloss": src["gloss"],
        "category": src["category"],
        "triggers": src.get("triggers", [src["gloss"].lower()]),
        "isWordTranslation": bool(src.get("isWordTranslation", False)),
        "rig": {
            "modelAssetPath": "assets/avatar/samanvaya_office_man_cc0.glb",
            "sha256": sha256,
            "boneConvention": "mixamorig_canonical",
            "requiredBones": used_bones,
            "resolvedAliases": resolved_aliases,
        },
        "timing": {
            "totalDurationMs": total_duration_ms,
            "transitionInMs": int(src.get("transitionInMs", 180)),
            "transitionOutMs": int(src.get("transitionOutMs", 180)),
            "startPoseId": "NEUTRAL_SIGNING_READY",
            "endPoseId": "NEUTRAL_SIGNING_READY",
        },
        "keyframes": kf_list,
        "nonManualMarkers": src.get("nonManualMarkers", []),
        "provenance": src["provenance"],
        "signerValidation": signer_validation,
        "extractionDiagnostics": diagnostics,
        "runtimeClip": {
            "id": src["gloss"],
            "category": src["category"],
            "durationMs": total_duration_ms,
            "isWordTranslation": bool(src.get("isWordTranslation", False)),
            "stageDurationsMs": stage_durations_ms,
            "stages": runtime_stages,
        },
    }

    errors = validate_asset_doc(asset_doc, glb_path)
    if errors:
        print(json.dumps({"ok": False, "errors": errors}, indent=2), file=sys.stderr)
        return 1

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(asset_doc, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({
        "ok": True,
        "output": str(out_path),
        "gloss": asset_doc["gloss"],
        "keyframeCount": len(kf_list),
        "mappedBones": len(used_bones),
        "totalDurationMs": total_duration_ms,
        "stageDurationsMs": stage_durations_ms,
        "maxAngleDeltaRad": max_delta,
        "diagnostics": diagnostics,
        "signerValidationStatus": signer_validation["status"],
    }, indent=2))
    return 0


def cmd_validate(args: argparse.Namespace) -> int:
    doc = json.loads(Path(args.input).read_text(encoding="utf-8"))
    errors = validate_asset_doc(doc, Path(args.glb))
    print(json.dumps({"ok": not errors, "errors": errors}, indent=2))
    return 0 if not errors else 1


def main() -> int:
    parser = argparse.ArgumentParser(description="SAMANVAYA v2 ISL Gesture Asset Pipeline (Phase B1)")
    sub = parser.add_subparsers(dest="command", required=True)

    p_rig = sub.add_parser("inspect-rig")
    p_rig.add_argument("--glb", default=str(DEFAULT_GLB_PATH))
    p_rig.set_defaults(func=cmd_inspect_rig)

    p_conv = sub.add_parser("convert")
    p_conv.add_argument("--input", required=True)
    p_conv.add_argument("--output", required=True)
    p_conv.add_argument("--glb", default=str(DEFAULT_GLB_PATH))
    p_conv.add_argument("--validation-record", default=None)
    p_conv.add_argument("--smoothing", type=float, default=None, help="SLERP smoothing alpha (0.05..1.0)")
    p_conv.add_argument("--min-confidence", type=float, default=0.5, help="Drop landmarks below confidence")
    p_conv.add_argument("--no-constraints", action="store_true", help="Disable anatomical joint limits")
    p_conv.add_argument("--return-to-neutral", action="store_true", help="Append smooth return to NEUTRAL_SIGNING_READY")
    p_conv.set_defaults(func=cmd_convert)

    p_val = sub.add_parser("validate")
    p_val.add_argument("--input", required=True)
    p_val.add_argument("--glb", default=str(DEFAULT_GLB_PATH))
    p_val.set_defaults(func=cmd_validate)

    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
