# Virtual 3D Sign Avatar Assets (Member 3)

This directory is exclusively owned by **Member 3 (Deaf & Sign Communication)** for the virtual 3D human avatar used to sign **Indian Sign Language (ISL)**.

## Phase 2B Assets & Licensing

- `avatar_stage.html` — Cross-platform Three.js + `GLTFLoader` stage runtime receiving commands (`init`, `playClip`, `resetToNeutral`, `pause`, `resume`, `stop`, `setHighContrast`, `setReduceMotion`, `dispose`) from Flutter (`package:web` on Web, `webview_flutter` on Android/iOS/macOS).
- `vendor/` — Bundled MIT-licensed **Three.js `0.136.0`** (`three.min.js`, `GLTFLoader.js`, `LICENSE.txt` — `Copyright © 2010-2021 three.js authors`).
- `temporary_humanoid_fixture.glb` — **Temporary articulated humanoid test fixture** (28 KB binary glTF 2.0 `SkinnedMesh` generated procedurally by `TemporaryHumanoidGlbFixture` with 42 articulated Mixamo-named bones, zero third-party/Mixamo copyright).
  - Used exclusively to validate live `.glb` loading, `SkinnedMesh` binding, bone mapping, and keyframe interpolation while a realistic open-licensed CC0 human avatar model remains pending.
  - **No Mixamo `.glb` assets (`xbot.glb`, `ybot.glb`) are committed here.**

## Production Open-Licensed Target Model
- Replace `temporary_humanoid_fixture.glb` with an explicitly **CC0 / open-licensed** rigged humanoid `.glb` with articulated finger bones (e.g., **MakeHuman CC0** exported via Blender or **Quaternius CC0** humanoid base character rigged with fingers) once selected and approved.
