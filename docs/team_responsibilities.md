# Team Responsibilities — Samanvaya

This document defines module ownership, shared boundaries, and coordination rules so all team members can build Samanvaya in parallel without merge conflicts.

## 1. Ownership Map

| Role / Member | Primary Scope | Owned Paths |
| --- | --- | --- |
| **Lead / Architecture & Integration** | Project architecture, Serverpod core config, auth integration, `app/` shell (`routes/`, `theme/`), `core/`, CI/validation, final integration, Git merges | `samanvaya_flutter/lib/app/`, `samanvaya_flutter/lib/core/`, `samanvaya_flutter/lib/main.dart`, `samanvaya_flutter/lib/driver.dart`, `samanvaya_flutter/lib/client.dart`, `samanvaya_server/lib/server.dart`, `samanvaya_server/config/`, `docs/` |
| **Member 2** | Feature Module 2 (_TBD_) | `samanvaya_flutter/lib/features/member_2/` (and assigned server module once agreed) |
| **Member 3** | Feature Module 3 (_TBD_) | `samanvaya_flutter/lib/features/member_3/` (and assigned server module once agreed) |
| **Member 4** | Feature Module 4 (_TBD_) | `samanvaya_flutter/lib/features/member_4/` (and assigned server module once agreed) |

> Shared directories (`samanvaya_flutter/lib/shared/`, `samanvaya_server/migrations/`, `samanvaya_client/`, and root `pubspec.yaml` / `pubspec.lock`) require coordination before editing.

## 2. Shared File Rules

Do **not** modify these files directly in a feature branch without coordinating with the lead:

- `pubspec.yaml` and `pubspec.lock` (avoid unnecessary dependencies)
- `samanvaya_flutter/lib/main.dart`, `driver.dart`, `client.dart`
- `samanvaya_flutter/lib/screens/greetings_screen.dart` and `sign_in_screen.dart`
- `samanvaya_server/lib/server.dart` and `samanvaya_server/lib/src/auth/*`
- `samanvaya_server/migrations/*`
- Generated files (`samanvaya_client/lib/src/protocol/*`, `samanvaya_server/lib/src/generated/*`)

## 3. Feature Branch & Integration Workflow

1. Agree on API and database contracts in [docs/api_contracts.md](./api_contracts.md) and [docs/database_contracts.md](./database_contracts.md) before coding.
2. Work on a dedicated feature branch (e.g., `feature/<module-name>`).
3. Keep changes scoped to your owned module whenever possible.
4. Run `dart analyze`, `dart format --output=none --set-exit-if-changed .`, and relevant `dart test` suites before opening a PR.
5. Never force-push or overwrite teammates' commits.

## 4. Feature Assignment Log (Placeholder)

Update once hackathon feature scopes are finalized:

| Module Folder | Final Feature Name | Owner | Status |
| --- | --- | --- | --- |
| `features/member_2/` | _TBD_ | Member 2 | Unassigned |
| `features/member_3/` | _TBD_ | Member 3 | Unassigned |
| `features/member_4/` | _TBD_ | Member 4 | Unassigned |
