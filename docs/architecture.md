# Architecture — Samanvaya

> **Tagline:** Connect Every Sense, Empower Every Ability.
>
> **Status:** Stage 4.4 Official Hybrid Architecture (branch: `integration`).

## 1. Confirmed Technology Stack

| Layer | Technology | Version / Notes |
| --- | --- | --- |
| **Frontend** | Flutter | Cross-platform UI (`samanvaya_flutter`) |
| **Language** | Dart | Workspace SDK `^3.12.2` (Dart `3.14.3` installed) |
| **Backend** | Serverpod | `4.2.0` (`samanvaya_server`) |
| **Database** | PostgreSQL | Embedded PostgreSQL in dev/test; optional Docker Compose config |
| **Client & Protocol** | Generated Serverpod client | `samanvaya_client` (generated from `samanvaya_server`, never edited manually) |
| **Authentication** | Serverpod Auth IDP (`serverpod_auth_idp_*`) | `4.2.0` — JWT tokens + email OTP/password IDP |
| **Deployment** | Serverpod Cloud | Managed by Member 1 via Serverpod App Studio |
| **Local Dev Runner** | Serverpod App Studio / Serverpod Runner | Hot reload, embedded database, logs, and live Flutter preview |

## 2. Hybrid System Overview

Real-time assistive processing runs **on-device** for offline resilience and low latency; Serverpod handles authentication, synced preferences, and saved AAC communication phrases.

```mermaid
flowchart LR
  subgraph Device["Flutter App (samanvaya_flutter)"]
    Shell["App Shell & Navigation (Member 4)"]
    Blind["Blind & Visual Assistance (Member 2)"]
    Sign["Deaf & Sign Communication + 3D Avatar (Member 3)"]
    EnvAcc["Environmental & Accessibility (Member 4)"]
    Core["Core Bootstrap, DI & Shared Services (Member 1)"]
    Shell --> Blind
    Shell --> Sign
    Shell --> EnvAcc
    Blind --> Core
    Sign --> Core
    EnvAcc --> Core
  end

  Core -->|"Typed RPC (samanvaya_client)"| Server["Serverpod 4.2.0 (Member 1)"]
  Server -->|"ORM & Migrations"| Postgres["PostgreSQL"]
  EnvAcc -.->|"Optional HTTPS (timeout/fallback)"| WeatherAPI["External Weather API"]
```

## 3. Existing Workspace Packages

| Package | Path | Owner | Responsibility |
| --- | --- | --- | --- |
| **Server** | `samanvaya_server/` | Member 1 | Server entry point, auth, `UserPreferences` & `QuickPhrase` endpoints, PostgreSQL config, migrations, cloud deployment, integration tests. |
| **Client** | `samanvaya_client/` | Generated (Member 1) | Auto-generated RPC client & serializable protocol models. Never edit manually. |
| **Flutter App** | `samanvaya_flutter/` | Hybrid (see ownership below) | `main.dart` bootstrap & `core/` (Member 1); app shell, `navigation/`, shared UI & theme (Member 4); feature modules (Members 2, 3, 4). |

## 4. Current vs. Target Flutter Structure

Current directories on `integration` retain `member_2/`, `member_3/`, and `member_4/` placeholders (do **not** rename yet — see migration strategy in [Team Responsibilities](./team_responsibilities.md)).

### Target Official Structure (`samanvaya_flutter/lib/`)

```text
samanvaya_flutter/lib/
├── main.dart                     # Member 1: App bootstrap & DI wiring
├── client.dart                   # Member 1: Serverpod Client initialization
├── driver.dart                   # Member 1: Serverpod App Studio entry point
├── navigation/                   # Member 4: App shell, router & main navigation
├── app/                          # Shared theme/shell (transitioning to Member 4 UI ownership)
│   ├── routes/                   # Stable route constants & route table
│   └── theme/                    # Accessible theme & sensory-friendly styling (Member 4)
├── core/                         # Member 1: Config, DI, constants, shared service interfaces
│   ├── config/
│   ├── constants/
│   ├── services/                 # PreferencesService, MockPreferencesService, client adapters
│   ├── utils/
│   └── widgets/
├── shared/                       # Shared primitives/widgets coordinated via single owners
│   ├── extensions/
│   ├── models/
│   └── widgets/
├── screens/                      # Starter Serverpod screens (greetings_screen, sign_in_screen) — preserved
└── features/
    ├── README.md
    ├── blind_assistance/         # Member 2 (current placeholder: member_2/)
    ├── sign_communication/       # Member 3 (current placeholder: member_3/)
    ├── environmental/            # Member 4 (current placeholder: member_4/)
    └── accessibility/            # Member 4 (current placeholder: member_4/)
```

### Target Namespaced Asset & Test Layout
- **Member 2:** `assets/blind_assistance/`, `test/features/blind_assistance/`
- **Member 3:** `assets/avatar/`, `assets/sign_animations/`, `test/features/sign_communication/`
- **Member 4:** `assets/environmental/`, `assets/accessibility/`, `test/features/environmental/`, `test/features/accessibility/`

## 5. Ownership Summary (Official Hybrid Split)

- **Member 1 — Backend & Integration (`integration`):** Serverpod `4.2.0`, PostgreSQL, migrations, `UserPreferences` & `QuickPhrase` APIs, generated client, `core/`, `main.dart` bootstrap, DI, dependencies, platform permissions, Serverpod Cloud deployment, integration & final testing.
- **Member 2 — Blind & Visual Assistance (`feature/member-2`):** Camera interface, object/person detection, basic obstacle awareness, OCR for documents/signboards, TTS announcements, vibration alerts, real-device testing.
- **Member 3 — Deaf & Sign Communication (`feature/member-3`):** Live STT, TTS, **exclusive owner** of virtual 3D human avatar, sign-language animations, text-to-sign demo, limited sign-to-speech gesture recognition, captions & communication UI. *(Environmental sound recognition is pending scope confirmation.)*
- **Member 4 — Environmental & Accessibility (`feature/member-4`):** GPS/location, weather & environmental alerts, optional motion sensors, accessibility profile & preference screens, AAC quick-phrase board, local-first visual schedules, sensory-friendly mode, main navigation & shared application UI/theme.

## 6. Using the Generated Serverpod Client

1. `samanvaya_flutter/lib/client.dart` initializes the global `client` instance using `getServerUrl()`, `FlutterConnectivityMonitor()`, and `FlutterAuthSessionManager()`.
2. Only `core/services/` adapters (and Member 1's shared service implementations) should call `client` RPCs directly — feature screens consume abstract service interfaces (`PreferencesService`, `QuickPhraseService`, `AccessibilityProfileService`).
3. Never hand-edit `samanvaya_client/lib/src/protocol/` or `samanvaya_server/lib/src/generated/`.

## 7. Related Documentation

- [Database Schema](./database_schema.md)
- [Database Contracts](./database_contracts.md)
- [API & Service Contracts](./api_contracts.md)
- [Integration Guide](./integration_guide.md)
- [Team Responsibilities](./team_responsibilities.md)
- [Team Development Checkpoint](./team_development_checkpoint.md)
