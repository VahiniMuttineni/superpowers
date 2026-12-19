# Feature Modules — Samanvaya

This directory contains independent feature modules for the Samanvaya Flutter frontend.

## Feature Module Ownership

The official Stage 4.4 directory layout is now established on `integration` (branch names remain unchanged):

| Folder(s) | Owner | Branch |
| --- | --- | --- |
| `blind_assistance/` *(+ `assets/blind_assistance/`, `test/features/blind_assistance/`)* | Member 2 — Blind & Visual Assistance | `feature/member-2` |
| `sign_communication/` *(+ `assets/avatar/`, `assets/sign_animations/`, `test/features/sign_communication/`)* | Member 3 — Deaf & Sign Communication *(exclusive 3D avatar owner)* | `feature/member-3` |
| `environmental/` & `accessibility/` *(+ `lib/navigation/`, theme, namespaced assets & tests)* | Member 4 — Environmental & Accessibility | `feature/member-4` |

## Structure of a Feature Module

Each feature module follows this standardized layout:

```text
features/<feature_name>/
├── screens/     # Full-page UI screens belonging to this feature
├── widgets/     # Reusable UI components used only inside this feature
├── services/    # Local AI/sensor/media interfaces, mocks, and platform adapters
├── models/      # Feature-specific UI/client models and state DTOs
└── providers/   # Feature state controllers / ChangeNotifiers / ValueNotifiers
```

- **`screens/`** — Route-level pages (keep business logic and raw RPC/sensor calls out of widgets).
- **`widgets/`** — Feature-private UI components. Promote to `lib/shared/widgets/` only when two or more modules share them.
- **`services/`** — Feature-scoped interfaces and implementations (use mocks until real hardware/plugins/backend are ready).
- **`models/`** — Feature-local client models. Do **not** duplicate generated `samanvaya_client` protocol models.
- **`providers/`** — State holders connecting `services/` to UI (prefer built-in `ChangeNotifier`/`ValueNotifier` unless Member 1 approves a package).

## Module Independence Rules

1. **No direct internal cross-feature imports.** Modules interact only via documented public interfaces (see [docs/api_contracts.md](../../../docs/api_contracts.md)).
2. **Member 3 exclusively owns the virtual 3D sign-language avatar**, animations, sign recognition, and text-to-sign implementation.
3. **Member 1 owns `main.dart`, `core/`, dependencies, permissions, migrations, and generated Serverpod files.** Request shared changes from Member 1.
4. **Member 4 owns `lib/navigation/`, shared app shell UI, and `lib/app/theme/`.**
5. **Privacy & offline rules:** Never persist raw camera frames, audio recordings, conversation transcripts, or precise GPS location history by default. Real-time features must run without waiting on the database.

## Naming & Validation

- Use `snake_case` for all directory and Dart file names.
- Run `dart analyze` and `dart format --output=none --set-exit-if-changed .` before opening a PR to `integration`.
