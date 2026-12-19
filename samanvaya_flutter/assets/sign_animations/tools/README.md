# SAMANVAYA ISL Gesture Asset Pipeline (v2)

This folder defines SAMANVAYA's licensed, signer-traceable gesture format (`samanvaya.isl_gesture.v2`) for `samanvaya_office_man_cc0.glb` (37 signing bones, SHA-256 `d468fb077ba7f30db5e07c403bc6ae179ef8165d62dcbdadd84ef0b85efddedb`).

## Three Separate Honesty Gates
1. **Mapping (`IslMappingStatus`)** — English input / variant (`namaste`, `namasthe`) matches a canonical gloss (`NAMASTE`).
2. **Animation (`AnimationAssetStatus`)** — A licensed, loadable v2 asset exists and passes bone + motion checks.
3. **Validation (`IslValidationStatus`)** — An independent fluent ISL signer has reviewed the avatar playback and signed off (`signer_validated`).

A gesture is **never** marked `isSupported: true` for production translation unless all three gates pass.

## Signer Reference Brief (First Gesture: `NAMASTE`)
See `../drafts/NAMASTE.intake.json`. Before importing:
- Signed consent & redistribution license (`CC0` or `CC-BY-4.0`) from the signer.
- Minimum **3 takes** at **30+ fps**, front straight-on + 45° oblique angle.
- Framing: head-to-hips with full arm/hand margin; plain matte background; fitted sleeves.
- **1 s neutral hold** before and after the sign.
- Confirm non-manual cues (head nod angle/timing, expression, gaze) and regional variants.

## CLI Usage
```bash
# 1. Verify CC0 avatar rig SHA-256 and all 37 canonical -> Unreal aliases
python3 assets/sign_animations/tools/gesture_asset_pipeline.py inspect-rig

# 2. Convert an original licensed source JSON (v2_keyframes | mixamo_euler | mediapipe_landmarks)
python3 assets/sign_animations/tools/gesture_asset_pipeline.py convert \
  --input assets/sign_animations/drafts/NAMASTE.source.json \
  --output assets/sign_animations/drafts/NAMASTE.v2.json

# 3. Validate any v2 gesture asset (exits non-zero on missing license, consent, bones, or motion)
python3 assets/sign_animations/tools/gesture_asset_pipeline.py validate \
  --input assets/sign_animations/drafts/NAMASTE.v2.json
```

Only after a fluent ISL signer approves playback of the `pending_review` clip should `--validation-record` be supplied and Member 1 register the approved asset directory in `pubspec.yaml`.
