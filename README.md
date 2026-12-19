# Samanvaya

> **Connect Every Sense, Empower Every Ability.**

Samanvaya is a hackathon project built with **Flutter**, **Dart**, **Serverpod 4.2.0**, and **PostgreSQL**.

## Tech Stack

- **Frontend:** Flutter (`samanvaya_flutter`)
- **Language:** Dart (workspace SDK `^3.12.2`)
- **Backend:** Serverpod `4.2.0` (`samanvaya_server`)
- **Database:** PostgreSQL (embedded PostgreSQL configured automatically for local dev and tests)
- **Generated Client:** `samanvaya_client`
- **Authentication:** Built-in Serverpod Auth IDP (`serverpod_auth_idp_*` `4.2.0`, JWT + Email IDP)

## Project Structure

```text
samanvaya/
├── pubspec.yaml                  # Dart workspace root
├── pubspec.lock
├── AGENTS.md                     # Serverpod App Studio & agent workflow rules
├── docs/                         # Architecture, contracts, integration & team docs
│   ├── architecture.md
│   ├── database_schema.md
│   ├── database_contracts.md
│   ├── api_contracts.md
│   ├── integration_guide.md
│   └── team_responsibilities.md
├── samanvaya_server/             # Serverpod 4.2.0 backend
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
        ├── app/
        │   ├── routes/           # App routing configuration
        │   └── theme/            # App theme & design system
        ├── core/
        │   ├── config/           # App configuration
        │   ├── constants/        # Shared constants
        │   ├── services/         # App-wide services
        │   ├── utils/            # Utilities & helpers
        │   └── widgets/          # Core infrastructure widgets
        ├── features/             # Independent feature modules
        │   ├── README.md         # Feature module conventions
        │   ├── member_2/
        │   ├── member_3/
        │   └── member_4/
        ├── screens/              # Starter greetings & sign-in screens
        ├── shared/
        │   ├── extensions/       # Shared Dart/Flutter extensions
        │   ├── models/           # Shared frontend UI models
        │   └── widgets/          # Shared reusable UI widgets
        ├── client.dart           # Serverpod client initialization
        ├── driver.dart           # Serverpod App Studio entry point
        └── main.dart             # Standard Flutter entry point
```

## Prerequisites

- **Flutter** (`^3.44.4` recommended; `3.50.3` verified)
- **Dart** (bundled with Flutter; `3.14.3` verified)
- **Serverpod CLI** (`4.2.0` — matches the project dependencies)
- **Git**
- **PostgreSQL (optional):** Not required for local development or testing because Serverpod `4.2.0` manages an embedded PostgreSQL database (`dataPath` in `config/development.yaml` and `config/test.yaml`).
- **Docker (optional):** Only needed if you want to run `samanvaya_server/docker-compose.yaml`.

## Local Setup & Validation

1. **Install workspace dependencies** (from project root):
   ```sh
   dart pub get
   ```
2. **Run static analysis:**
   ```sh
   dart analyze
   ```
3. **Verify formatting:**
   ```sh
   dart format --output=none --set-exit-if-changed .
   ```
4. **Run Serverpod server tests** (uses embedded test PostgreSQL):
   ```sh
   cd samanvaya_server
   dart test
   ```
5. **Run the app:** Open this folder in **Serverpod App Studio** to start the Serverpod server, embedded PostgreSQL database, and live Flutter preview together.

## Documentation

- [Architecture](docs/architecture.md)
- [Database Schema](docs/database_schema.md)
- [Database Contracts](docs/database_contracts.md)
- [API Contracts](docs/api_contracts.md)
- [Integration Guide](docs/integration_guide.md)
- [Team Responsibilities](docs/team_responsibilities.md)
- [Feature Module Conventions](samanvaya_flutter/lib/features/README.md)

## Important Notes

- Do **not** edit generated files in `samanvaya_client/lib/src/protocol/` or `samanvaya_server/lib/src/generated/`.
- Do **not** commit `samanvaya_server/config/passwords.yaml` or other secrets.
- Coordinate changes to shared files, migrations, and root dependencies before committing.
