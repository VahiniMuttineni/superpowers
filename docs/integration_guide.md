# Integration Guide — Samanvaya

This guide explains how team members integrate Flutter feature modules with the Serverpod `4.2.0` backend and the generated `samanvaya_client` package without breaking shared code.

## 1. Calling Serverpod from Flutter

The Serverpod client is initialized once in `samanvaya_flutter/lib/client.dart`:

```dart
late final Client client;

Future<void> initializeClient() async {
  client = Client(await serverUrl)
    ..connectivityMonitor = FlutterConnectivityMonitor()
    ..authSessionManager = FlutterAuthSessionManager();
  unawaited(client.auth.initialize());
}
```

### Recommended Usage in Feature Modules

1. Import the app client and (when referencing generated model types) `samanvaya_client`:
   ```dart
   import 'package:samanvaya/client.dart';
   import 'package:samanvaya_client/samanvaya_client.dart';
   ```
2. Keep RPC calls inside your feature's `services/` layer rather than scattering direct calls inside deep UI widgets:
   ```dart
   // Example using the existing starter endpoint:
   final Greeting response = await client.greeting.hello('Samanvaya');
   ```
3. **Never** edit generated files in:
   - `samanvaya_client/lib/src/protocol/`
   - `samanvaya_server/lib/src/generated/`
   - `samanvaya_server/test/integration/test_tools/`

## 2. Keeping `samanvaya_client` in Sync

When you add or modify an endpoint or `.spy.yaml` model in `samanvaya_server`:

1. Keep **Serverpod App Studio** (or the Serverpod runner) running — it regenerates client/server code automatically on save.
2. If no runner/MCP is active, regenerate manually:
   ```sh
   cd samanvaya_server
   serverpod generate
   ```
3. If your `.spy.yaml` change adds/alters a database `table:`, create and apply a migration via **Serverpod App Studio** (Server menu) or Serverpod MCP (`create_migration`, `apply_migrations`).
4. Commit the updated `samanvaya_server`, `samanvaya_client`, and migration files together so teammates stay in sync.

## 3. Integrating an Independent Feature Module

- Build all feature-specific screens, widgets, controllers, and API wrappers inside your own folder (`samanvaya_flutter/lib/features/member_X/`).
- Avoid direct imports from another member's feature folder.
- When ready to expose your feature to the app shell:
  1. Export only the public entry screen/API from your module.
  2. Coordinate changes to `lib/app/routes/`, `lib/app/theme/`, `lib/main.dart`, or `lib/driver.dart` with the project lead.
  3. Move genuinely reusable UI widgets, models, or extensions into `lib/shared/`.
  4. Move app-wide config, constants, services, or utils into `lib/core/`.

## 4. Local Running & Preview (Serverpod App Studio)

- Open the project root in **Serverpod App Studio** to run the Serverpod server, embedded PostgreSQL database, and Flutter live preview together.
- Do not launch separate `flutter run` or `serverpod start` processes alongside Serverpod App Studio unless explicitly needed.
- Use **Hot Restart** in Serverpod App Studio if a preview appears stale after structural changes.

## 5. Pre-Merge Validation Checklist

Run from the workspace root before committing or opening a pull request:

```sh
dart pub get
dart analyze
dart format --output=none --set-exit-if-changed .
```

Run server integration tests from `samanvaya_server/`:

```sh
cd samanvaya_server
dart test
```

Ensure:
- No edits to `config/passwords.yaml` or other gitignored secrets.
- No unrelated formatting diffs or unapproved dependency additions.
- Documentation in `docs/` (`api_contracts.md`, `database_schema.md`, `database_contracts.md`) is updated alongside backend contract changes.
