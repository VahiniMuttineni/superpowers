# Samanvaya

> **Connect Every Sense, Empower Every Ability.**

Samanvaya is a hackathon project built with **Flutter**, **Dart**, **Serverpod 4.2.0**, and **PostgreSQL**, using a hybrid on-device + backend architecture.

## Tech Stack

- **Frontend:** Flutter (`samanvaya_flutter`)
- **Language:** Dart (workspace SDK `^3.12.2`)
- **Backend:** Serverpod `4.2.0` (`samanvaya_server`)
- **Database:** PostgreSQL (embedded PostgreSQL configured automatically for local dev & tests)
- **Generated Client:** `samanvaya_client`
- **Authentication:** Built-in Serverpod Auth IDP (`serverpod_auth_idp_*` `4.2.0`, JWT + Email IDP)
- **Deployment Target:** Serverpod Cloud (managed via Serverpod App Studio)

## Team Structure (Official Hybrid Division)

| Member | Role | Branch | Target Module(s) |
| --- | --- | --- | --- |
| **Member 1** | Backend & Integration | `integration` | `samanvaya_server/`, `samanvaya_client/`, `lib/core/`, `lib/main.dart`, deps, permissions, migrations, Serverpod Cloud |
| **Member 2** | Blind & Visual Assistance | `feature/member-2` | `features/blind_assistance/`, `assets/blind_assistance/`, `test/features/blind_assistance/` |
| **Member 3** | Deaf & Sign Communication *(owns 3D avatar)* | `feature/member-3` | `features/sign_communication/`, `assets/avatar/`, `assets/sign_animations/`, `test/features/sign_communication/` |
| **Member 4** | Environmental & Accessibility | `feature/member-4` | `features/environmental/`, `features/accessibility/`, `navigation/`, shared UI & theme, namespaced assets & tests |

## Current Repository Structure

```text
samanvaya/
├── pubspec.yaml                  # Dart workspace root
├── pubspec.lock
├── AGENTS.md                     # Serverpod App Studio & agent workflow rules
├── docs/                         # Architecture, contracts, checkpoint & team docs
│   ├── architecture.md
│   ├── database_schema.md
│   ├── database_contracts.md
│   ├── api_contracts.md
│   ├── integration_guide.md
│   ├── team_responsibilities.md
│   └── team_development_checkpoint.md
├── samanvaya_server/             # Serverpod 4.2.0 backend (Member 1)
│   ├── config/                   # development, test, staging, production, generator
│   ├── lib/
│   │   ├── server.dart           # Server entry point (Auth, Web, Cloud Storage)
│   │   └── src/
│   │       ├── auth/             # EmailIdpEndpoint & JwtRefreshEndpoint
│   │       ├── greetings/        # Starter Greeting model & endpoint
│   │       ├── web/              # Relic web routes & widgets
│   │       └── generated/        # Auto-generated server code (do not edit)
│   ├── migrations/               # Initial migration (20261219072944033)
│   └── test/                     # Integration tests (withServerpod)
├── samanvaya_client/             # Auto-generated RPC client & protocol (do not edit)
│   └── lib/src/protocol/
└── samanvaya_flutter/            # Flutter frontend
    └── lib/
        ├── app/                  # routes/, theme/
        ├── core/                 # config/, constants/, services/, utils/, widgets/
        ├── navigation/           # Main navigation & app shell (Member 4)
        ├── features/             # Independent feature modules
        │   ├── README.md
        │   ├── blind_assistance/   # Member 2
        │   ├── sign_communication/ # Member 3
        │   ├── environmental/      # Member 4
        │   └── accessibility/      # Member 4
        ├── screens/              # Starter greetings & sign-in screens
        ├── shared/               # extensions/, models/, widgets/
        ├── client.dart           # Serverpod client initialization
        ├── driver.dart           # Serverpod App Studio entry point
        └── main.dart             # App bootstrap (Member 1)
```

## Prerequisites

- **Flutter** (`^3.44.4`; `3.50.3` verified)
- **Dart** (bundled with Flutter; `3.14.3` verified)
- **Serverpod CLI** (`4.2.0`)
- **Git** (use a GitHub noreply email locally for this public repo)
- **PostgreSQL / Docker:** Optional locally (Serverpod `4.2.0` embeds PostgreSQL).

## Local Setup & Validation

```sh
dart pub get
dart analyze
dart format --output=none --set-exit-if-changed .
cd samanvaya_server && dart test
```

Open this folder in **Serverpod App Studio** to run the server, embedded PostgreSQL database, and live Flutter preview together.

## Documentation

- [Architecture](docs/architecture.md)
- [Database Schema](docs/database_schema.md)
- [Database Contracts](docs/database_contracts.md)
- [API & Service Contracts](docs/api_contracts.md)
- [Integration Guide](docs/integration_guide.md)
- [Team Responsibilities](docs/team_responsibilities.md)
- [Team Development Checkpoint](docs/team_development_checkpoint.md)
- [Feature Module Conventions](samanvaya_flutter/lib/features/README.md)

## Important Notes

- Do **not** edit generated files in `samanvaya_client/lib/src/protocol/` or `samanvaya_server/lib/src/generated/`.
- Do **not** commit `samanvaya_server/config/passwords.yaml`, `samanvaya_server/.env`, or other secrets.
- Coordinate shared files, dependencies, permissions, and migrations through **Member 1**.
