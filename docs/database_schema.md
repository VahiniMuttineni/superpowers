# Database Schema — Samanvaya

> **Status:** Stage 5.3 Database Models & Migration Applied to Local Dev (branch: `integration`).
>
> `UserPreferences` and `QuickPhrase` `.spy.yaml` models are generated and migrated locally (`20261219100158768-preferences-and-quick-phrases`). RPC endpoints and real Flutter backend adapters are **not** implemented yet.

## 1. Database Engine & Configuration

- **Engine:** PostgreSQL
- **Framework:** Serverpod `4.2.0` (ORM, `.spy.yaml` code generation, and SQL migrations)
- **Local Development:** Embedded PostgreSQL via `dataPath: .serverpod/development/pgdata` in `samanvaya_server/config/development.yaml`
- **Testing:** Isolated embedded PostgreSQL via `dataPath: .serverpod/test/pgdata` and `port: 0` in `samanvaya_server/config/test.yaml`
- **Optional Docker Compose:** `samanvaya_server/docker-compose.yaml` (environment variables externalized; local values stored in gitignored `samanvaya_server/.env`)
- **Redis:** Disabled in both development and test configs (`redis.enabled: false`)

## 2. Finalized MVP Design Decisions

- Reuse Serverpod `4.2.0`'s built-in authentication (`serverpod_auth_core` + `serverpod_auth_idp`) and built-in display profile (`serverpod_auth_core_profile`).
- Do **not** create duplicate `users`, `passwords`, `sessions`, or `user_profiles` tables.
- Reference authenticated users via Serverpod's existing `AuthUser` **UUIDv7** primary key (`serverpod_auth_core_user.id`).
- Use standard Serverpod **integer (`serial`) primary keys** (`id: int?, defaultPersist=serial`) for custom Samanvaya tables.
- Support **guest / offline assistance**: core accessibility features work without signing in and never block on network or database availability.
- **Language MVP:** Start with English (`'en'`) while keeping BCP-47 language support extensible.
- **Local preference caching:** Evaluate `shared_preferences` for lightweight on-device caching of `UserPreferences`, guest quick phrases, and local-first visual schedules (no dependency added yet; Member 1 coordinates).
- **Server-authoritative versioning:** `UserPreferences.version` (`int`, starting at `1`, incremented server-side on every write) supports optimistic concurrency while preserving unsynced local edits.
- **Alert safety:** Warn users before disabling all three alert channels (`audioAlertsEnabled`, `hapticAlertsEnabled`, `visualAlertsEnabled`).
- **Privacy defaults:** Do **not** persist raw camera frames, microphone/audio recordings, conversation transcripts, or precise GPS location history by default.
- **Visual schedules:** Keep **local-first** on-device unless cloud sync is explicitly approved later.
- **Deferred tables:** Do **not** add remote push notification (`device_registration`) or emergency contact (`user_emergency_contact`) tables unless required by confirmed features.

## 3. Existing Baseline Schema (`20261219072944033`)

The initial migration (`samanvaya_server/migrations/20261219072944033/definition.sql`) creates **35 tables** and **0 custom application tables**:

- **Auth Core (5):** `serverpod_auth_core_user` (PK `uuid` v7), `serverpod_auth_core_profile` (`userName`, `fullName`, `email`, `imageId`), `serverpod_auth_core_profile_image`, `serverpod_auth_core_session`, `serverpod_auth_core_jwt_refresh_token`.
- **Auth IDP (15):** active email account/OTP/reset/request tables (4), pre-created unused provider tables (9), rate-limiting/challenge tables (2).
- **Serverpod System (15):** cloud storage (3), future calls (2), health metrics (2), logging/method metadata (5), runtime/migrations (3).
- **Existing DTO:** `samanvaya_server/lib/src/greetings/greeting.spy.yaml` (`Greeting` — non-table DTO).

## 4. Entity-Relationship Diagram

```mermaid
erDiagram
  serverpod_auth_core_user ||--o| serverpod_auth_core_profile : "1:1 built-in"
  serverpod_auth_core_profile ||--o| serverpod_auth_core_profile_image : "0..1 built-in"
  serverpod_auth_core_user ||--o{ serverpod_auth_core_session : "1:N built-in"
  serverpod_auth_core_user ||--o{ serverpod_auth_core_jwt_refresh_token : "1:N built-in"
  serverpod_auth_core_user ||--o{ serverpod_auth_idp_email_account : "1:N built-in"
  serverpod_auth_core_user ||--o| user_preferences : "1:1 MVP (CASCADE)"
  serverpod_auth_core_user ||--o{ quick_phrase : "1:N MVP AAC (CASCADE)"

  serverpod_auth_core_user {
    uuid id PK "UUIDv7"
    timestamp createdAt
    json scopeNames
    boolean blocked
  }

  user_preferences {
    bigint id PK "bigserial"
    uuid authUserId FK "UNIQUE, NOT NULL"
    text preferredLanguage "default 'en'"
    text voiceLocale "nullable"
    double textScale "default 1.0"
    boolean highContrast "default false"
    boolean reduceMotion "default false"
    boolean sensoryFriendlyMode "default false"
    boolean simplifiedLayout "default false"
    boolean captionsEnabled "default true"
    boolean audioAlertsEnabled "default true"
    boolean hapticAlertsEnabled "default true"
    boolean visualAlertsEnabled "default true"
    bigint version "default 1 (server-authoritative)"
    timestamp createdAt "default now"
    timestamp updatedAt "default now"
  }

  quick_phrase {
    bigint id PK "bigserial"
    uuid authUserId FK "NOT NULL (indexed)"
    text label "max 60 chars"
    text phraseText "max 300 chars"
    text category "default 'general'"
    text locale "default 'en'"
    bigint sortOrder "default 0"
    boolean isFavorite "default false"
    timestamp createdAt "default now"
    timestamp updatedAt "default now"
  }
```

## 5. Shared Entity 1: `UserPreferences` (Implemented — Migration `20261219100158768-preferences-and-quick-phrases`)

Model path: `samanvaya_server/lib/src/preferences/user_preferences.spy.yaml`

> **PostgreSQL mapping note:** Serverpod `4.2.0` maps Dart `int` to PostgreSQL `bigint` (`bigserial` for primary key `id`, `bigint` for `version` and `sortOrder`).

```yaml
### Per-user accessibility, sensory-friendly, language, and alert delivery preferences.
class: UserPreferences
table: user_preferences
fields:
  id: int?, defaultPersist=serial
  authUser: module:serverpod_auth_core:AuthUser?, relation(onDelete=Cascade)
  preferredLanguage: String, default='en'
  voiceLocale: String?
  textScale: double, default=1.0
  highContrast: bool, default=false
  reduceMotion: bool, default=false
  sensoryFriendlyMode: bool, default=false
  simplifiedLayout: bool, default=false
  captionsEnabled: bool, default=true
  audioAlertsEnabled: bool, default=true
  hapticAlertsEnabled: bool, default=true
  visualAlertsEnabled: bool, default=true
  version: int, default=1
  createdAt: DateTime, default=now
  updatedAt: DateTime, default=now

indexes:
  user_preferences_auth_user_id_unique_idx:
    fields: authUserId
    unique: true
```

### Sensory-Friendly Mode Preference Review (Stage 4.4 Addition)
Two minimal, non-medical boolean toggles support Member 4's sensory-friendly mode without duplicating profile tables:
- **`sensoryFriendlyMode`** (`bool`, default `false`) — Enables calmer, lower-stimulation UI defaults (muted accents, gentler feedback cadence, reduced flash intensity).
- **`simplifiedLayout`** (`bool`, default `false`) — Optional clutter reduction (larger spacing, fewer simultaneous cards/badges).

*(Note: `reduceMotion`, `highContrast`, `textScale`, and the three alert-channel toggles already cover motion, contrast, sizing, and sensory output channels.)*

### Validation & Concurrency Summary
- `authUserId`: always derived from `session.authenticated?.authUserId`; `UNIQUE NOT NULL` FK with `ON DELETE CASCADE`.
- `preferredLanguage`: non-empty BCP-47 tag (MVP `'en'`, max 16 chars, regex `^[a-zA-Z]{2,3}(-[a-zA-Z0-9]{2,8})*$`).
- `voiceLocale`: nullable; valid BCP-47 tag if set; blank normalized to `null`.
- `textScale`: finite `double` in `[0.8, 2.0]`.
- `version`: starts at `1`, incremented server-side on every write; clients pass `expectedVersion` for optimistic concurrency.
- `createdAt` / `updatedAt`: server-controlled UTC timestamps.

### Guest / Offline & Post-Login Sync
- Real-time assistance and safety alerts always read cached local preferences immediately (never blocked on network or DB).
- Local cache tracks `preferences`, `baseServerVersion` (`int?`), and `isDirty` (`bool`).
- On sign-in / reconnect:
  - No server row -> create with `expectedVersion: null` (`version = 1`).
  - Clean local copy (`isDirty == false`) -> adopt server row.
  - Dirty local copy (`isDirty == true`) & `baseServerVersion == server.version` -> save and increment `version`.
  - Conflict (`baseServerVersion != server.version`, including guest edits) -> **preserve unsynced local edits** and return conflict state with both `local` and `server` copies for explicit user choice.
- On sign-out: clear auth tokens and `baseServerVersion`; retain non-personal local display preferences for continuity.

## 6. Shared Entity 2: `QuickPhrase` (Implemented — Migration `20261219100158768-preferences-and-quick-phrases`)

Model path: `samanvaya_server/lib/src/quick_phrases/quick_phrase.spy.yaml`

```yaml
### Saved AAC quick-communication phrase owned by an authenticated user.
class: QuickPhrase
table: quick_phrase
fields:
  id: int?, defaultPersist=serial
  authUser: module:serverpod_auth_core:AuthUser?, relation(onDelete=Cascade)
  label: String
  phraseText: String
  category: String, default='general'
  locale: String, default='en'
  sortOrder: int, default=0
  isFavorite: bool, default=false
  createdAt: DateTime, default=now
  updatedAt: DateTime, default=now

indexes:
  quick_phrase_auth_user_sort_idx:
    fields: authUserId, sortOrder
  quick_phrase_auth_user_category_idx:
    fields: authUserId, category
```

### Field Rules & Ordering
| Field | Dart Type | Nullability | Default | Validation |
| --- | --- | --- | --- | --- |
| `id` | `int?` | DB PK | `serial` | Server-assigned |
| `authUser` / `authUserId` | `AuthUser?` / `UuidValue` | DB `NOT NULL` | From session | Never trust client value; `ON DELETE CASCADE` |
| `label` | `String` | Non-null | — | Trimmed, 1–60 chars (short button title) |
| `phraseText` | `String` | Non-null | — | Trimmed, 1–300 chars (text spoken or displayed) |
| `category` | `String` | Non-null | `'general'` | Lowercase slug, 1–32 chars (e.g., `'general'`, `'needs'`, `'greetings'`, `'urgent'`) |
| `locale` | `String` | Non-null | `'en'` | Valid BCP-47 tag (max 16 chars) |
| `sortOrder` | `int` | Non-null (`bigint` in PostgreSQL) | `0` | Integer `>= 0` (explicit user ordering) |
| `isFavorite` | `bool` | Non-null | `false` | Boolean |
| `createdAt` / `updatedAt` | `DateTime` | Non-null | `now` (UTC) | Server-controlled |

- **Default list ordering:** `isFavorite DESC`, `sortOrder ASC`, `id ASC`.
- **Guest / offline behavior:** Ship a small built-in default English phrase set locally on-device; guest edits stay local until synced (or merged) after sign-in.
- **No media/transcript storage:** Stores short user-authored communication phrases only — never microphone recordings or conversation transcripts.

## 7. Data Intentionally NOT Stored in PostgreSQL (MVP)

| Feature / Domain | Storage Decision |
| --- | --- |
| Member 2 camera frames, detections, OCR captures | Ephemeral on-device memory only — **do not persist by default** |
| Member 3 audio streams, live captions, transcripts | Ephemeral on-device memory only — **do not persist by default** |
| Member 3 avatar 3D assets & sign animations | Bundled locally under `assets/avatar/` and `assets/sign_animations/` |
| Member 4 GPS coordinates & location history | Ephemeral on-device only — **do not persist precise location history by default** |
| Member 4 weather responses & motion sensor streams | Ephemeral / short-lived in-memory cache |
| Member 4 visual schedules | **Local-first** on-device storage unless cloud sync is explicitly approved later |
| Remote push tokens (`device_registration`) | **Deferred** (out of MVP) |
| Emergency contacts (`user_emergency_contact`) | **Deferred** (out of MVP) |

## 8. Applied Migrations Log

| Migration ID | Summary | Local Dev DB Status |
| --- | --- | --- |
| `20261219072944033` | Initial baseline (35 Serverpod auth/system tables) | Applied |
| `20261219100158768-preferences-and-quick-phrases` | Added `user_preferences` and `quick_phrase` tables, indexes, and `ON DELETE CASCADE` FKs to `serverpod_auth_core_user` | Applied & verified via `psql` |

Never hand-edit `samanvaya_server/lib/src/generated/`, `samanvaya_client/lib/src/protocol/`, `definition.sql`, `definition.json`, `definition_project.json`, `migration.json`, or `migration_registry.txt`.

## 9. Remaining Decisions (Before Stage 5 Migrations)

1. Confirm `shared_preferences` as the local cache dependency for preferences, guest phrases, and local-first visual schedules.
2. Confirm whether `UserProfileEditBaseEndpoint` should be exposed in Stage 5 so users can edit `userName` / `fullName` / avatar in `serverpod_auth_core_profile`.
3. Confirm maximum saved `quick_phrase` count per user (proposed MVP guardrail: `100` phrases/user).
4. Confirm whether disabling all three alert channels shows a warning confirmation allowing override, or blocks disabling the last active channel.
5. Confirm whether environmental sound recognition (previously under Member 3) is in scope for any owner or deferred post-MVP.
