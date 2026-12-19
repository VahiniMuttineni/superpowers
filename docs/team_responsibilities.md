# Team Responsibilities — Samanvaya

> **Connect Every Sense, Empower Every Ability.**
>
> **Status:** Stage 4.4 Official Hybrid Work Division (supersedes all earlier feature allocations).

## 1. Branch Strategy (Preserved)

| Branch | Owner / Feature | Remote Status (verified via `git fetch origin`) |
| --- | --- | --- |
| `main` | Stable, verified release/demo branch | `dc724ef` (baseline only) |
| `integration` | Member 1 — Backend & Integration | `dc724ef` (baseline only) |
| `feature/member-2` | Member 2 — Blind & Visual Assistance | `dc724ef` (no teammate commits yet) |
| `feature/member-3` | Member 3 — Deaf & Sign Communication | `dc724ef` (no teammate commits yet) |
| `feature/member-4` | Member 4 — Environmental & Accessibility | `dc724ef` (no teammate commits yet) |

> **Branch names remain unchanged.** Do **not** rename existing `member_2`, `member_3`, or `member_4` directories until the coordinated migration step in Section 5 is executed.

## 2. Official Responsibilities & Single-Owner File Matrix

### Member 1 — Backend & Integration (`integration`)
- **Responsibilities:** Serverpod `4.2.0` backend, PostgreSQL & migrations, user profiles & accessibility preference models, APIs for saving settings and communication phrases, generated Serverpod client, shared protocol & service contracts, Serverpod Cloud deployment, dependency & platform permission coordination, `main.dart` bootstrap, integration & final testing.
- **Exclusively owned paths:**
  - `pubspec.yaml`, `pubspec.lock`, `samanvaya_flutter/pubspec.yaml`, `samanvaya_server/pubspec.yaml`, `samanvaya_client/pubspec.yaml`
  - Platform permissions & manifests (`android/`, `ios/`, `macos/`, `web/`, `windows/`, `linux/`)
  - `samanvaya_flutter/lib/main.dart`, `driver.dart`, `client.dart`
  - `samanvaya_flutter/lib/core/` (`config/`, `constants/`, `services/`, `utils/`, `widgets/`)
  - `samanvaya_flutter/lib/screens/` (preserved starter `greetings_screen.dart`, `sign_in_screen.dart`)
  - `samanvaya_server/` (all backend code, `config/`, `migrations/`, `test/`)
  - `samanvaya_client/` (auto-generated — never hand-edit)
  - `.github/workflows/`, `AGENTS.md`

### Member 2 — Blind & Visual Assistance (`feature/member-2`)
- **Responsibilities:** Camera permissions & UI, object & person detection, basic obstacle awareness, OCR for documents & signboards, TTS voice announcements, vibration alerts, real-device testing.
- **Target owned paths** *(current placeholder: `lib/features/member_2/`)*:
  - `samanvaya_flutter/lib/features/blind_assistance/`
  - `samanvaya_flutter/assets/blind_assistance/`
  - `samanvaya_flutter/test/features/blind_assistance/`

### Member 3 — Deaf & Sign Communication (`feature/member-3`)
- **Responsibilities:** Live speech-to-text, text-to-speech, **exclusive owner** of virtual 3D human avatar integration, sign-language animation creation & integration, text-to-sign avatar demo, limited sign-to-speech gesture recognition, captions & communication UI.
- **Target owned paths** *(current placeholder: `lib/features/member_3/`)*:
  - `samanvaya_flutter/lib/features/sign_communication/`
  - `samanvaya_flutter/assets/avatar/`
  - `samanvaya_flutter/assets/sign_animations/`
  - `samanvaya_flutter/test/features/sign_communication/`
- **Pending scope confirmation:** Environmental sound recognition (alarms, horns, doorbells) was in earlier docs but is not explicitly assigned in the official Stage 4.4 division.

### Member 4 — Environmental & Accessibility (`feature/member-4`)
- **Responsibilities:** GPS & location-based features, weather info & environmental alerts, motion sensors if useful, accessibility profile & preference screens, AAC communication board with quick phrases, local-first visual schedules, sensory-friendly mode, **main navigation & shared application UI & theme**.
- **Target owned paths** *(current placeholder: `lib/features/member_4/`)*:
  - `samanvaya_flutter/lib/features/environmental/`
  - `samanvaya_flutter/lib/features/accessibility/`
  - `samanvaya_flutter/lib/navigation/` (app shell & main navigation)
  - `samanvaya_flutter/lib/app/theme/` (shared accessibility & sensory-friendly theme)
  - `samanvaya_flutter/lib/shared/` (shared UI widgets/models/extensions — single-owner coordinated with Member 1 for non-UI helpers)
  - `samanvaya_flutter/assets/environmental/`, `samanvaya_flutter/assets/accessibility/`
  - `samanvaya_flutter/test/features/environmental/`, `samanvaya_flutter/test/features/accessibility/`

## 3. Single-Owner Rule for Every Shared File

| Shared File / Area | Single Owner | Rule for Other Members |
| --- | --- | --- |
| `samanvaya_flutter/lib/main.dart` (bootstrap & DI) | Member 1 | Do not edit; Member 4 exposes app shell widget imported by `main.dart` |
| `samanvaya_flutter/lib/navigation/` & app shell UI | Member 4 | Do not edit; request new routes/tab tweaks from Member 4 |
| `samanvaya_flutter/lib/app/routes/` (stable route constants) | Member 4 *(reviewed by Member 1)* | Use constants only; never hardcode route strings |
| `samanvaya_flutter/lib/app/theme/` | Member 4 | Consume `Theme.of(context)` / shared tokens |
| `samanvaya_flutter/lib/core/` (DI, `PreferencesService`, client wrappers) | Member 1 | Request new shared contracts via PR/issue |
| `pubspec.yaml`, `pubspec.lock`, platform manifests | Member 1 | Submit dependency/permission requests to Member 1 |
| `samanvaya_server/migrations/`, `samanvaya_client/` | Member 1 | Never edit manually or create competing migrations |
| `assets/avatar/`, `assets/sign_animations/` | Member 3 | Exclusive owner (read-only contract if consumed elsewhere) |

## 4. Database Ownership Matrix

| Member | Owned Serverpod Tables | Access Rules | Migration Authority |
| --- | --- | --- | --- |
| **Member 1** | `user_preferences`, `quick_phrase` *(planned MVP tables)*; built-in auth/profile config | Implements & validates endpoints; derives `authUserId` from session | **Exclusive owner** |
| **Member 2** | None (ephemeral on-device camera/OCR/detections) | Consumes `PreferencesService` | Request via Member 1 |
| **Member 3** | None (ephemeral audio/captions; bundled avatar assets) | Consumes `PreferencesService` | Request via Member 1 |
| **Member 4** | None (visual schedules local-first; GPS/weather ephemeral) | Consumes `PreferencesService`, `QuickPhraseService`, `AccessibilityProfileService` | Request via Member 1 |

## 5. Safe Coordinated Folder Migration Strategy (`member_X/` → Official Names)

Verified via `git fetch origin` and `git ls-remote --heads origin`: **all 5 branches are still at baseline `dc724ef` with zero teammate commits.** No files will be duplicated or overwritten during migration.

**Executed only once approved in a single dedicated Checkpoint 1 PR on `integration`:**
1. Freeze feature branch edits briefly (notify team before executing).
2. On `integration`, Member 1 runs `git mv` (preserving Git history) — never copy-and-leave-duplicates:
   - `samanvaya_flutter/lib/features/member_2` → `samanvaya_flutter/lib/features/blind_assistance`
   - `samanvaya_flutter/lib/features/member_3` → `samanvaya_flutter/lib/features/sign_communication`
   - `samanvaya_flutter/lib/features/member_4` → split cleanly into `samanvaya_flutter/lib/features/environmental` and `samanvaya_flutter/lib/features/accessibility`
   - Create `lib/navigation/`, `assets/{blind_assistance,avatar,sign_animations,environmental,accessibility}/`, and `test/features/{blind_assistance,sign_communication,environmental,accessibility}/`.
3. Update `samanvaya_flutter/lib/features/README.md`, `README.md`, and route imports in that same single commit.
4. Run `dart analyze`, `dart format --output=none --set-exit-if-changed .`, and merge into `integration`.
5. Push `origin/integration`; Members 2, 3, and 4 immediately run `git fetch origin && git merge origin/integration` on their unchanged branches (`feature/member-2`, `feature/member-3`, `feature/member-4`).
