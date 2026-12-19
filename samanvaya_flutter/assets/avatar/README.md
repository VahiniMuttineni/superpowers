# Virtual 3D Sign Avatar Assets (Member 3)

This directory is exclusively owned by **Member 3 (Deaf & Sign Communication)** for the virtual 3D human avatar used in **SAMANVAYA**.

## Stage B Assets & Licensing

- `samanvaya_office_man_cc0.glb` — **Primary realistic humanoid avatar** (`3,440,148 B` / `3.28 MB`, SHA-256 `d468fb077ba7f30db5e07c403bc6ae179ef8165d62dcbdadd84ef0b85efddedb`).
  - Exported as plain glTF 2.0 (no `VRMC_*` extensions) from `https://github.com/ffunch/vrm-avatar-maker` (`office_man` preset) with textures capped at `≤1024×1024` (`body`, suit) / `≤512×512` (hair, shoes, eyes, brows, lashes).
  - License: **CC0 1.0** per source asset metadata. See [ATTRIBUTION.md](ATTRIBUTION.md) for per-component credits.
  - Rig: `55` Unreal-style joints with identity rest rotations and **30 articulated finger bones** (`thumb/index/middle/ring/pinky_01..03_{l,r}`).
- `avatar_stage.html` — Cross-platform Three.js `0.136.0` + `GLTFLoader` stage runtime using the warm-ivory SAMANVAYA editorial palette (`#F7F4EA` light / `#0B0B0E` high contrast), supporting chunked GLB upload (`avatarChunkStart` / `avatarChunk`), `avatarUrl`, `avatarBase64`, `init`, `playClip`, `resetToNeutral`, `pause`, `resume`, `stop`, `setHighContrast`, `setReduceMotion`, and `dispose`.
- `vendor/` — Bundled MIT-licensed **Three.js `0.136.0`** (`three.min.js`, `GLTFLoader.js`, `LICENSE.txt` — `Copyright © 2010-2021 three.js authors`).
- `temporary_humanoid_fixture.glb` — Legacy 29 KB cuboid test fixture retained only for backward compatibility with unit tests. Not used as the default runtime avatar.

## Content & Asset Registration Notes

- **No Adobe Mixamo models (`xbot.glb`, `ybot.glb`) and no Sign-Kit animation JSON files are included.**
- Any pose currently demonstrated via `HumanoidAvatarAssets.technicalTestPoseClip()` is an **original renderer technical test pose**, NOT a verified ISL sign.
- Registration of `assets/avatar/` in `samanvaya_flutter/pubspec.yaml` is coordinated with **Member 1**.
