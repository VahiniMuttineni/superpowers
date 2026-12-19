# Architecture — Samanvaya

> **Tagline:** Connect Every Sense, Empower Every Ability.

## 1. Confirmed Technology Stack

| Layer | Technology | Version / Notes |
| --- | --- | --- |
| **Frontend** | Flutter | Cross-platform UI (`samanvaya_flutter`) |
| **Language** | Dart | Workspace SDK constraint `^3.12.2` (Dart `3.14.3` installed) |
| **Backend** | Serverpod | `4.2.0` (`samanvaya_server`) |
| **Database** | PostgreSQL | Embedded PostgreSQL in dev/test via Serverpod `dataPath`; optional Docker Compose config provided |
| **Client & Protocol** | Generated Serverpod client | `samanvaya_client` (generated from `samanvaya_server`, never edited manually) |
| **Authentication** | Serverpod Auth IDP (`serverpod_auth_idp_*`) | `4.2.0` — JWT token management + email OTP/password IDP |
| **Local Dev Runner** | Serverpod App Studio / Serverpod Runner | Hot reload, embedded database, logs, and live Flutter preview |

## 2. System Overview

```mermaid
flowchart LR
  Flutter["Flutter App (samanvaya_flutter)"] -->|"Generated RPC calls via client"| Client["samanvaya_client (Generated Protocol & Client)"]
  Client -->|"HTTP / WebSocket"| Server["Serverpod 4.2.0 Server (samanvaya_server)"]
  Server -->|"ORM & Migrations"| Postgres["PostgreSQL Database"]
  Server -->|"Auth & Cloud Storage"| BuiltIn["Built-in Serverpod Services (JWT, Email IDP, Relic Web)"]
```

- All frontend-to-backend communication flows through the generated `samanvaya_client` package.
- Data models defined in `.spy.yaml` files and endpoint classes in `samanvaya_server` are the single source of truth; Serverpod generates both server and client serialization/RPC code.
- No custom backend layer should duplicate Serverpod's built-in RPC, ORM, authentication, or web server features.

## 3. Existing Workspace Packages

Samanvaya uses a single Dart workspace defined in root `pubspec.yaml` with three packages:

| Package | Path | Responsibility |
| --- | --- | --- |
| **Server** | `samanvaya_server/` | Backend entry point (`lib/server.dart`), endpoints, `.spy.yaml` models, database migrations, PostgreSQL config, Relic web server routes, cloud storage wiring, integration tests. |
| **Client** | `samanvaya_client/` | Auto-generated RPC client (`Client`) and shared serializable protocol classes mirroring `samanvaya_server`. Do **not** edit files under `lib/src/protocol/` manually. |
| **Flutter App** | `samanvaya_flutter/` | Frontend application (`lib/main.dart`, `lib/driver.dart`, `lib/client.dart`), UI screens, theming, routing, and modular features. Depends on `samanvaya_client`. |

## 4. Flutter Frontend Folder Structure (`samanvaya_flutter/lib/`)

```text
samanvaya_flutter/lib/
├── app/
│   ├── routes/        # Route definitions, route names, and navigation configuration
│   └── theme/         # App-wide ThemeData, color schemes, typography, accessibility styles
├── core/
│   ├── config/        # App configuration and environment-specific settings
│   ├── constants/     # Global constants (keys, limits, static labels)
│   ├── services/      # App-wide service wrappers (e.g., Serverpod client helpers, platform services)
│   ├── utils/         # Stateless helper functions, formatters, validators
│   └── widgets/       # Core layout/primitive widgets reused at the app infrastructure level
├── features/
│   ├── README.md      # Conventions for independent feature modules
│   ├── member_2/      # Independent feature module (Owner: Member 2)
│   ├── member_3/      # Independent feature module (Owner: Member 3)
│   └── member_4/      # Independent feature module (Owner: Member 4)
├── screens/           # Starter Serverpod screens (greetings_screen.dart, sign_in_screen.dart) — preserved
├── shared/
│   ├── extensions/    # Dart/Flutter extension methods shared across features
│   ├── models/        # Client-side UI/view models shared by multiple features
│   └── widgets/       # Reusable UI components shared by multiple features
├── client.dart        # Serverpod Client initialization and global access
├── driver.dart        # Entry point used by Serverpod App Studio (with flutter_driver)
└── main.dart          # Standard Flutter app entry point
```

### Layer Responsibilities

- **`app/`** — Application shell configuration: routing (`routes/`) and visual design/accessibility theme (`theme/`).
- **`core/`** — Cross-cutting, non-feature infrastructure: environment config (`config/`), constants (`constants/`), reusable app services (`services/`), pure utilities (`utils/`), and foundational widgets (`widgets/`).
- **`features/`** — Self-contained vertical feature slices owned by individual team members.
- **`shared/`** — Reusable UI widgets, pure frontend models, and extensions shared between **two or more** feature modules. Avoid moving feature-specific logic here.

## 5. Independent Feature Modules

The `samanvaya_flutter/lib/features/` directory currently reserves three isolated placeholder modules:

- **`features/member_2/`** — Independent workspace for Member 2's feature.
- **`features/member_3/`** — Independent workspace for Member 3's feature.
- **`features/member_4/`** — Independent workspace for Member 4's feature.

Key rules:
1. Features must **not** import internal files directly from another feature folder.
2. Code shared across multiple features must be placed in `lib/shared/` or `lib/core/`.
3. Placeholder names (`member_2`, `member_3`, `member_4`) may be renamed to domain feature names once finalized by the team.
4. See [samanvaya_flutter/lib/features/README.md](../samanvaya_flutter/lib/features/README.md) for the standardized internal layout (`screens/`, `widgets/`, `services/`, `models/`, `providers/`).

## 6. Using the Generated Serverpod Client

1. `samanvaya_flutter/lib/client.dart` initializes the global `client` instance using `getServerUrl()`, `FlutterConnectivityMonitor()`, and `FlutterAuthSessionManager()`.
2. Feature modules should call backend endpoints through `client` from `package:samanvaya/client.dart` (or through a thin wrapper inside `lib/core/services/` or the feature's `services/` layer).
3. Protocol models generated into `samanvaya_client` can be imported via `package:samanvaya_client/samanvaya_client.dart`.
4. Whenever server endpoints or `.spy.yaml` models change, regenerate `samanvaya_client` via the Serverpod runner / `serverpod generate` — **never** hand-edit files in `samanvaya_client/lib/src/protocol/` or `samanvaya_server/lib/src/generated/`.

## 7. Authentication & Starter Baseline (Preserved)

- **Server auth:** Configured in `samanvaya_server/lib/server.dart` using `JwtConfigFromPasswords()` and `ServerpodCloudEmailIdpConfig(appDisplayName: 'samanvaya')`.
- **Auth endpoints:** `EmailIdpEndpoint` (`email_idp_endpoint.dart`) and `JwtRefreshEndpoint` (`jwt_refresh_endpoint.dart`).
- **Sample endpoint & screen:** `GreetingEndpoint` (`greeting_endpoint.dart`), `Greeting` model (`greeting.spy.yaml`), and `GreetingsScreen` / `SignInScreen` in `samanvaya_flutter/lib/screens/`.
- These starter components remain intact until the team explicitly plans changes.

## 8. Related Documentation

- [Database Schema](./database_schema.md)
- [Database Contracts](./database_contracts.md)
- [API Contracts](./api_contracts.md)
- [Integration Guide](./integration_guide.md)
- [Team Responsibilities](./team_responsibilities.md)
