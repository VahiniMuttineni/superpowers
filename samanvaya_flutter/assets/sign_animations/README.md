# Indian Sign Language (ISL) Animation Assets (Member 3)

This directory is exclusively owned by **Member 3 (Deaf & Sign Communication)**.

## Provenance & Licensing Notice (31 JSON Clips EXCLUDED FROM GIT COMMIT)

- The extracted keyframe JSON files (`default_pose.json`, `words/HOME.json`, `words/PERSON.json`, `words/TIME.json`, `words/YOU.json`, and `alphabets/A.json` through `Z.json`) are **intentionally excluded from commits and pushes** until upstream redistribution rights are confirmed:
  1. **ResQSign** (`SanjithaBolisetti/ResQSign-An-Intelligent-Sign-Language-System-for-Interaction-and-Emergency-Assistance`, `LICENSE` = MIT, `Copyright (c) 2026 Sanjitha Bolisetti`)
  2. **Sign-Kit** (`spectre900/Sign-Kit-An-Avatar-based-ISL-Toolkit`, upstream origin from 2022 commits — **no `LICENSE` file in upstream repository**, footer states `© 2022 Copyright`).
- Because `Sign-Kit` lacks an explicit open-source license file and appears to be the upstream source imported by `ResQSign`, **redistribution rights for those keyframe JSON files remain unresolved** and they are not redistributed in VCS.
- `isl_vocabulary_manifest.json` stays committed strictly as metadata with `"assetsIncluded": false` and `"distributionStatus": "excluded_pending_licensing"` so runtime services never attempt to load missing JSON files silently.
- **Linguistic Validation Disclaimer:** None of the referenced animations (`HOME`, `PERSON`, `TIME`, `YOU`, `A`–`Z`) have been independently validated by an ISL-fluent reviewer yet.

## Extraction Fidelity Summary
- `31` files verified (`default_pose.json`, `4` words, `26` alphabets), `1,600` bone operations, `0` structural mismatches, max floating-point rounding difference `4.90e-07` rad (`30` duplicate bone-push entries preserved verbatim from upstream `Sign-Kit` JS files).
- `durationMs` values (`1200–1900 ms` words, `900 ms` letters) are SAMANVAYA playback stage estimates derived from upstream frame-based `speed = 0.1` rad/frame and `pause = 800 ms` defaults.

## A–Z Fingerspelling Fallback Policy
- `A.json`–`Z.json` are ISL two-handed/single-handed letter shapes intended **strictly as an explicit character-by-character fingerspelling fallback** via `BundledTextToSignService.buildFingerspellingFallback`.
- **Fingerspelling is NOT equivalent to translating an ISL word or sentence** and does not produce a grammatically correct ISL sentence.
