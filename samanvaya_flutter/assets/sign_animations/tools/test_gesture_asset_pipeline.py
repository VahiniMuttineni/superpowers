#!/usr/bin/env python3
"""Unit tests for SAMANVAYA Phase B1 gesture_asset_pipeline.py."""

from __future__ import annotations

import math
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gesture_asset_pipeline as pipe


def build_rest_hand_landmarks(side: str, wrist: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> list[dict[str, float]]:
    """Builds 21 MediaPipe-style landmarks matching the CC0 GLB rest T-pose."""
    sx = 1.0 if side == "Left" else -1.0
    pts: dict[int, tuple[float, float, float]] = {0: wrist}

    def add_pt(idx: int, parent: int, d: tuple[float, float, float], length: float) -> None:
        dn = pipe.v_norm(d)
        px, py, pz = pts[parent]
        pts[idx] = (px + dn[0] * length, py + dn[1] * length, pz + dn[2] * length)

    # Knuckle MCP positions relative to wrist (exact CC0 GLB offsets).
    pts[1] = (wrist[0] + 0.0425 * sx, wrist[1] - 0.0004, wrist[2] + 0.0218)
    pts[5] = (wrist[0] + 0.1120 * sx, wrist[1] + 0.0018, wrist[2] + 0.0165)
    pts[9] = (wrist[0] + 0.1083 * sx, wrist[1] + 0.0059, wrist[2] - 0.0111)
    pts[13] = (wrist[0] + 0.0997 * sx, wrist[1] + 0.0048, wrist[2] - 0.0309)
    pts[17] = (wrist[0] + 0.0880 * sx, wrist[1] - 0.0022, wrist[2] - 0.0493)

    for finger, chain in pipe.FINGER_CHAINS.items():
        for suffix, a_idx, b_idx in chain:
            canonical = f"mixamorig{side}Hand{suffix}"
            add_pt(b_idx, a_idx, pipe.CC0_REST_DIRECTIONS[canonical], 0.028)

    return [{"x": pts[i][0], "y": pts[i][1], "z": pts[i][2], "visibility": 0.99} for i in range(21)]


class GesturePipelinePhaseB1Tests(unittest.TestCase):
    def test_cc0_rig_has_37_bones_and_30_fingers(self) -> None:
        sha, nodes = pipe.read_glb_info(pipe.DEFAULT_GLB_PATH)
        self.assertEqual(sha, pipe.EXPECTED_CC0_SHA256)
        missing = {c: a for c, a in pipe.CANONICAL_TO_CC0_ALIAS.items() if a not in nodes}
        self.assertEqual(missing, {})
        self.assertEqual(len(pipe.CANONICAL_TO_CC0_ALIAS), 37)
        fingers = [b for b in pipe.CANONICAL_TO_CC0_ALIAS if "Hand" in b and b not in ("mixamorigLeftHand", "mixamorigRightHand")]
        self.assertEqual(len(fingers), 30)

    def test_rest_pose_hand_landmarks_yield_near_identity_for_all_32_hand_bones(self) -> None:
        left_hand = build_rest_hand_landmarks("Left", (0.66, 1.38, 0.0))
        right_hand = build_rest_hand_landmarks("Right", (-0.66, 1.38, 0.0))
        frames = [
            {
                "timeMs": 500,
                "pose": {
                    "left_shoulder": {"x": 0.16, "y": 1.38, "z": 0.0},
                    "left_elbow": {"x": 0.41, "y": 1.38, "z": 0.0},
                    "left_wrist": {"x": 0.66, "y": 1.38, "z": 0.0},
                    "right_shoulder": {"x": -0.16, "y": 1.38, "z": 0.0},
                    "right_elbow": {"x": -0.41, "y": 1.38, "z": 0.0},
                    "right_wrist": {"x": -0.66, "y": 1.38, "z": 0.0},
                },
                "left_hand": left_hand,
                "right_hand": right_hand,
            }
        ]
        kfs, diag = pipe.convert_mediapipe_frames(frames)
        self.assertEqual(len(kfs), 1)
        bones = kfs[0]["bones"]
        # 2 arms + 2 forearms + 2 wrists + 30 fingers = 36 bones (no nose provided -> neck omitted).
        self.assertEqual(len(bones), 36)
        self.assertEqual(diag["missingHandFrames"], {"left_hand": 0, "right_hand": 0})
        for name, data in bones.items():
            q = tuple(data["rotationQuat"])
            angle = pipe.q_angle_to(q, (0.0, 0.0, 0.0, 1.0))
            self.assertLess(angle, 0.08, f"Expected near-identity on rest pose for {name}, got angle={angle:.4f}")

    def test_wrist_roll_basis_captures_palm_facing_rotation(self) -> None:
        base = build_rest_hand_landmarks("Right")
        # Rotate entire hand +90 degrees around X (palm roll!).
        q_roll = pipe.q_from_euler_xyz(math.pi / 2, 0.0, 0.0)
        rolled = []
        for pt in base:
            rx, ry, rz = pipe.q_rotate(q_roll, (pt["x"], pt["y"], pt["z"]))
            rolled.append({"x": rx, "y": ry, "z": rz, "visibility": 0.99})
        q_palm = pipe.q_from_palm_landmarks("Right", {i: rolled[i] for i in range(21)})
        self.assertIsNotNone(q_palm)
        self.assertLess(pipe.q_angle_to(q_palm, q_roll), 0.05)

    def test_missing_or_low_confidence_hand_omits_bones_without_fabrication(self) -> None:
        right_hand = build_rest_hand_landmarks("Right", (-0.66, 1.38, 0.0))
        # Drop confidence on index tip (landmark 8).
        right_hand[8]["visibility"] = 0.1
        frames = [
            {
                "timeMs": 500,
                "pose": {
                    "left_shoulder": {"x": 0.16, "y": 1.38, "z": 0.0},
                    "left_elbow": {"x": 0.41, "y": 1.38, "z": 0.0},
                    "left_wrist": {"x": 0.66, "y": 1.38, "z": 0.0},
                    "right_shoulder": {"x": -0.16, "y": 1.38, "z": 0.0},
                    "right_elbow": {"x": -0.41, "y": 1.38, "z": 0.0},
                    "right_wrist": {"x": -0.66, "y": 1.38, "z": 0.0},
                },
                "right_hand": right_hand,
            }
        ]
        kfs, diag = pipe.convert_mediapipe_frames(frames, min_confidence=0.5)
        bones = kfs[0]["bones"]
        self.assertEqual(diag["missingHandFrames"]["left_hand"], 1)
        self.assertNotIn("mixamorigLeftHand", bones)
        self.assertNotIn("mixamorigLeftHandIndex1", bones)
        # Right hand index3 omitted because landmark 8 is below confidence threshold!
        self.assertIn("mixamorigRightHandIndex2", bones)
        self.assertNotIn("mixamorigRightHandIndex3", bones)

    def test_anatomical_joint_constraints_clamp_hyperextension(self) -> None:
        bad_finger = pipe.q_from_euler_xyz(0.0, 0.0, -1.6)  # Impossible backward bend on right finger PIP.
        clamped_q, was_clamped = pipe.clamp_joint_quaternion("mixamorigRightHandIndex2", bad_finger)
        self.assertTrue(was_clamped)
        _, _, rz = pipe.q_to_euler_xyz(clamped_q)
        self.assertGreaterEqual(rz, -0.151)

        bad_elbow = pipe.q_from_euler_xyz(0.0, 0.0, 1.8)  # Hyperextended right elbow.
        clamped_el, was_el = pipe.clamp_joint_quaternion("mixamorigRightForeArm", bad_elbow)
        self.assertTrue(was_el)
        _, _, ez = pipe.q_to_euler_xyz(clamped_el)
        self.assertLessEqual(ez, 0.451)

    def test_hemisphere_safe_slerp_smoothing_handles_negated_quaternion(self) -> None:
        q1 = pipe.q_from_euler_xyz(0.0, 0.0, 0.4)
        q2 = pipe.q_from_euler_xyz(0.0, 0.0, 0.6)
        q2_neg = (-q2[0], -q2[1], -q2[2], -q2[3])
        kfs = [
            {"timeMs": 100, "bones": {"mixamorigRightHandIndex1": {"rotationQuat": list(q1)}}},
            {"timeMs": 200, "bones": {"mixamorigRightHandIndex1": {"rotationQuat": list(q2_neg)}}},
        ]
        out = pipe.smooth_keyframes(kfs, alpha=0.5)
        q_mid = tuple(out[1]["bones"]["mixamorigRightHandIndex1"]["rotationQuat"])
        expected = pipe.q_from_euler_xyz(0.0, 0.0, 0.5)
        self.assertLess(pipe.q_angle_to(q_mid, expected), 0.01)

    def test_ear_midpoint_neck_baseline_eliminates_nose_protrusion_pitch(self) -> None:
        frames = [
            {
                "timeMs": 0,
                "pose": {
                    "nose": {"x": 0.0, "y": 1.65, "z": 0.22},
                    "left_ear": {"x": 0.08, "y": 1.66, "z": 0.04},
                    "right_ear": {"x": -0.08, "y": 1.66, "z": 0.04},
                    "left_shoulder": {"x": 0.16, "y": 1.38, "z": 0.0},
                    "right_shoulder": {"x": -0.16, "y": 1.38, "z": 0.0},
                },
            }
        ]
        kfs, diag = pipe.convert_mediapipe_frames(frames)
        self.assertEqual(diag["neckMode"], "ear_midpoint_baseline_delta")
        rx, ry, rz = pipe.q_to_euler_xyz(tuple(kfs[0]["bones"]["mixamorigNeck"]["rotationQuat"]))
        self.assertAlmostEqual(rx, pipe.NEUTRAL_NECK_PITCH_RAD, places=3)
        self.assertAlmostEqual(ry, 0.0, places=3)
        self.assertAlmostEqual(rz, 0.0, places=3)

    def test_distal_pip_dip_joints_use_pure_hinge_flexion_without_twist(self) -> None:
        rh = build_rest_hand_landmarks("Right", (-0.66, 1.38, 0.0))
        # Rotate index intermediate & distal segments purely downward to simulate ~60 deg curl.
        q_curl = pipe.q_from_euler_xyz(0.0, 0.0, 1.05)
        p6 = (rh[6]["x"], rh[6]["y"], rh[6]["z"])
        d12 = pipe.q_rotate(q_curl, pipe.CC0_REST_DIRECTIONS["mixamorigRightHandIndex2"])
        rh[7] = {"x": p6[0] + d12[0] * 0.028, "y": p6[1] + d12[1] * 0.028, "z": p6[2] + d12[2] * 0.028, "visibility": 0.99}
        d23 = pipe.q_rotate(q_curl, pipe.CC0_REST_DIRECTIONS["mixamorigRightHandIndex3"])
        rh[8] = {"x": rh[7]["x"] + d23[0] * 0.028, "y": rh[7]["y"] + d23[1] * 0.028, "z": rh[7]["z"] + d23[2] * 0.028, "visibility": 0.99}
        frames = [
            {
                "timeMs": 100,
                "pose": {
                    "right_shoulder": {"x": -0.16, "y": 1.38, "z": 0.0},
                    "right_elbow": {"x": -0.41, "y": 1.38, "z": 0.0},
                    "right_wrist": {"x": -0.66, "y": 1.38, "z": 0.0},
                },
                "right_hand": rh,
            }
        ]
        kfs, diag = pipe.convert_mediapipe_frames(frames)
        rx, ry, rz = pipe.q_to_euler_xyz(tuple(kfs[0]["bones"]["mixamorigRightHandIndex2"]["rotationQuat"]))
        self.assertAlmostEqual(rx, 0.0, places=3)
        self.assertAlmostEqual(ry, 0.0, places=3)
        self.assertGreater(rz, 0.7)
        self.assertEqual(diag["clampedJointCount"], 0)

    def test_return_to_neutral_appends_neutral_signing_ready_stage(self) -> None:
        raw_frames = [
            {
                "timeMs": 200,
                "pose": {
                    "right_shoulder": {"x": -0.16, "y": 1.38, "z": 0.0},
                    "right_elbow": {"x": -0.16, "y": 1.68, "z": 0.0},
                    "right_wrist": {"x": -0.16, "y": 1.92, "z": 0.0},
                },
            }
        ]
        kfs, stages, durations, _, diag = pipe.compile_keyframes(
            "mediapipe_landmarks",
            raw_frames,
            return_to_neutral=True,
            transition_out_ms=420,
        )
        self.assertTrue(diag["returnedToNeutral"])
        self.assertEqual(kfs[-1]["label"], "return_to_neutral_signing_ready")
        self.assertEqual(durations[-1], 420)
        neutral = pipe.neutral_signing_ready_quats()
        q_arm = tuple(kfs[-1]["bones"]["mixamorigRightArm"]["rotationQuat"])
        self.assertLess(pipe.q_angle_to(q_arm, neutral["mixamorigRightArm"]), 0.005)
        self.assertEqual(len(stages), len(kfs))


if __name__ == "__main__":
    unittest.main()
