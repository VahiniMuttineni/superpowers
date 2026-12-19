# Virtual 3D Avatar Asset Attribution (Member 3)

## `samanvaya_office_man_cc0.glb`

- **Source repository:** https://github.com/ffunch/vrm-avatar-maker (`office_man` preset, exported as plain glTF 2.0 `.glb` with `VRMC_*` extensions stripped via `plainGLB()`).
- **License:** **CC0 1.0 Universal (Public Domain Dedication)** per source `ASSETS.md` metadata (generator code itself is MIT, `Copyright (c) 2026 Flemming Funch`).
- **SHA-256:** `d468fb077ba7f30db5e07c403bc6ae179ef8165d62dcbdadd84ef0b85efddedb`
- **Size & optimization:** `3,440,148` bytes (`3.28 MB`). Textures capped client-side in Stage A preparation (`body` and `male_elegantsuit01` at `1024×1024` JPEG; `short01`, `shoes01`, `eyes`, `eyelashes01`, `eyebrow001` at `≤512×512`).
- **Geometry & rig:** `10` meshes, `10` materials, `26,534` vertices, `31,026` triangles, `1` skin, `55` Unreal-style translation-only joints (identity rest rotations, **30 articulated finger bones**), sparse facial morph targets preserved.
- **Extensions used:** None (plain glTF 2.0).

### Component Credits (CC0 — courtesy attribution)

| Component | Author | License |
|---|---|---|
| Base humanoid mesh, skin & eye textures (`body`, `eyes`) | MakeHuman team (via MPFB2) | CC0 |
| `eyelashes01`, `eyebrow001`, `teeth_front`, `tongue01` | MakeHuman team | CC0 |
| Hair (`short01` — Short, side part) | MakeHuman team | CC0 |
| Clothing (`male_elegantsuit01` — Suit and tie) | MakeHuman team | CC0 |
| Shoes (`shoes01` — Shoes 1) | MakeHuman team | CC0 |
| Glasses (`spamrakuen_sagerfrogs_glasses_01`) | spamrakuen | CC0 |
| Browser export pipeline (`vrm-avatar-maker`) | Flemming Funch | MIT |

## Bundled Runtime Libraries (`vendor/`)

- **Three.js `0.136.0` & `GLTFLoader.js`:** MIT License (`Copyright © 2010-2021 three.js authors`) — see `vendor/LICENSE.txt`.

## Exclusions

- No Adobe Mixamo models (`xbot.glb`, `ybot.glb`) are included.
- No Sign-Kit-derived animation JSON files are included pending redistribution rights verification.
