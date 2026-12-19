# Feature Modules — Samanvaya

This directory contains independent feature modules for the Samanvaya Flutter frontend. Each team member owns their assigned module (`member_2/`, `member_3/`, `member_4/`) until final feature names are agreed upon.

## Structure of a Feature Module

Each member module (`member_2/`, `member_3/`, `member_4/`) follows this standardized layout:

```text
features/<feature_name>/
├── screens/     # Full-page UI screens belonging to this feature
├── widgets/     # Reusable UI components used only inside this feature
├── services/    # Feature API wrappers (calling samanvaya_client) and external/platform integrations
├── models/      # Feature-specific UI/client models and state DTOs
└── providers/   # Feature state controllers / ChangeNotifiers / providers (no extra state package required)
```

### Purpose of Each Folder

- **`screens/`** — Route-level pages for the feature. Keep layout and navigation orchestration here rather than business logic or raw RPC calls.
- **`widgets/`** — Smaller UI components specific to this feature. Promote a widget to `lib/shared/widgets/` only when two or more features need it.
- **`services/`** — Communication with the Serverpod backend (via `client` from `package:samanvaya/client.dart`) and any feature-scoped device/platform services.
- **`models/`** — Client-side models, view states, or helper data structures scoped to this feature. Serverpod protocol models live in `samanvaya_client` (generated from `samanvaya_server`) and should not be duplicated here.
- **`providers/`** — State holders and coordination logic connecting `services/` to `screens/`/`widgets/`. Use built-in Flutter primitives (`ChangeNotifier`, `ValueNotifier`, `StatefulWidget`) unless the team explicitly approves adding a state-management package.

## Module Independence Rules

1. **Do not import directly across features.**  
   A file inside `features/member_2/` must not import internal files from `features/member_3/` or `features/member_4/`.
2. **Promote shared code instead of duplicating or coupling.**
   - Reusable UI components, display models, and Dart extensions used by **two or more features** belong in `lib/shared/` (`widgets/`, `models/`, `extensions/`).
   - App-wide constants, configuration, services, utilities, and base widgets belong in `lib/core/`.
   - Routing and theme configuration belong in `lib/app/`.
3. **Use the generated Serverpod client (`samanvaya_client`).**  
   Make backend calls through `client` from `package:samanvaya/client.dart` (or injected services from `lib/core/services/`). Never edit generated files under `samanvaya_client/lib/src/protocol/`.
4. **Preserve starter files until coordinated changes are approved.**  
   Do not modify `main.dart`, `driver.dart`, `client.dart`, or `lib/screens/` (`greetings_screen.dart`, `sign_in_screen.dart`) inside a feature branch without coordinating with the team.

## Naming & Workflow Conventions

- Use `snake_case` for all directory and Dart file names.
- Keep one primary widget or class per file where practical.
- When ready to rename a placeholder directory (`member_2`, `member_3`, `member_4`), rename it to a descriptive feature name (e.g., `live_captions`, `voice_assist`) and update its exports/routes in a dedicated commit.
- Run `dart analyze` and `dart format --output=none --set-exit-if-changed .` before opening a pull request.
