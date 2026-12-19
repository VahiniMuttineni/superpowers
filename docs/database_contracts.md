# Database Contracts — Samanvaya

This document tracks agreed data ownership, access rules, constraints, validation, and migration boundaries for PostgreSQL tables in Samanvaya.

## 1. Status (Stage 5.3)

- **Baseline migration (`20261219072944033`):** 35 Serverpod framework/auth tables (managed by Serverpod; never alter manually).
- **Migration `20261219100158768-preferences-and-quick-phrases` (applied to local dev DB):**
  1. `user_preferences` (1:1 with `AuthUser`, optimistic concurrency via `version`, sensory-friendly mode fields)
  2. `quick_phrase` (1:N with `AuthUser`, saved AAC communication phrases consumed by Member 4)
- **PostgreSQL integer mapping:** Serverpod `4.2.0` maps Dart `int` to PostgreSQL `bigint` (`bigserial` primary keys, `bigint` for `version` and `sortOrder`).
- **Endpoints & real Flutter adapters:** Pending Stage 5.4.
- **Built-in profile reuse:** Reuse `serverpod_auth_core_profile` / `serverpod_auth_core_profile_image` for user display profiles rather than creating a custom user profile table.
- **No other PostgreSQL tables required for MVP.**

## 2. General Contract Rules

- **Single source of truth:** Table models live in `.spy.yaml` files under `samanvaya_server/lib/src/`.
- **Exclusive migration owner:** **Member 1** approves, generates, and applies all migrations so `migrations/migration_registry.txt` never conflicts.
- **Never trust client identity:** Derive `authUserId` exclusively from `session.authenticated?.authUserId`.
- **Standard PKs:** Use `id: int?, defaultPersist=serial` for custom tables; link users via `module:serverpod_auth_core:AuthUser?, relation(onDelete=Cascade)`.
- **Privacy defaults:** Never store manual passwords, disability/medical diagnoses, raw camera frames, audio recordings, conversation transcripts, or precise GPS location history by default.
- **Offline safety:** Real-time detection, captions, alerts, and avatar playback must never block on PostgreSQL availability.
- **Secrets:** Keep database passwords in `samanvaya_server/config/passwords.yaml` and `samanvaya_server/.env` (both gitignored).

## 3. Shared MVP Table Contracts

### 3.1 `user_preferences`
- **Owner:** Member 1 (Backend & Integration)
- **Primary consumers:** Member 4 (accessibility profile & preference screens, sensory-friendly mode, theme), Member 2 (alert/TTS/language flags), Member 3 (caption/TTS/language flags)
- **Planned model file:** `samanvaya_server/lib/src/preferences/user_preferences.spy.yaml`
- **Primary key:** `id` (`int?, defaultPersist=serial` → PostgreSQL `bigserial` / `bigint PK`)
- **Unique constraints & FK:**
  - Unique btree index `user_preferences_auth_user_id_unique_idx` on `authUserId`
  - `authUser: module:serverpod_auth_core:AuthUser?, relation(onDelete=Cascade)` (`ON DELETE CASCADE` when account deleted)
- **Fields (including Stage 4.4 sensory-friendly additions):**
  - `preferredLanguage` (`String`, default `'en'`, BCP-47 max 16 chars)
  - `voiceLocale` (`String?`, nullable BCP-47 max 16 chars)
  - `textScale` (`double`, default `1.0`, finite in `[0.8, 2.0]`)
  - `highContrast` (`bool`, default `false`)
  - `reduceMotion` (`bool`, default `false`)
  - `sensoryFriendlyMode` (`bool`, default `false`)
  - `simplifiedLayout` (`bool`, default `false`)
  - `captionsEnabled` (`bool`, default `true`)
  - `audioAlertsEnabled` (`bool`, default `true`)
  - `hapticAlertsEnabled` (`bool`, default `true`)
  - `visualAlertsEnabled` (`bool`, default `true`)
  - `version` (`int`, default `1`, server-authoritative)
  - `createdAt`, `updatedAt` (`DateTime`, default `now`, server-controlled UTC)
- **Allowed operations:** `getMyPreferences`, `saveMyPreferences(input, expectedVersion)`, `resetMyPreferences(expectedVersion)` — strictly scoped to `session.authenticated!.authUserId`.
- **Optimistic concurrency:** Create expects `expectedVersion == null` (`version = 1`); update requires `expectedVersion == current.version` inside a transaction/row lock and increments `version + 1`. Mismatches return a typed conflict result carrying the latest server row without silently overwriting unsynced local edits.
- **Guest/offline behavior:** Cached on-device; warn users before disabling all three alert channels simultaneously. On sign-out, clear auth tokens and `baseServerVersion` while retaining non-personal display preferences.
- **Migration tag:** `20261219100158768-preferences-and-quick-phrases` *(applied to local dev DB)*
- **Status:** Schema & Migration Implemented (Endpoints pending Stage 5.4)

### 3.2 `quick_phrase`
- **Owner:** Member 1 (Backend & schema) | **Primary consumer:** Member 4 (AAC Communication Board)
- **Planned model file:** `samanvaya_server/lib/src/quick_phrases/quick_phrase.spy.yaml`
- **Primary key:** `id` (`int?, defaultPersist=serial` → PostgreSQL `bigserial` / `bigint PK`)
- **Foreign key & indexes:**
  - `authUser: module:serverpod_auth_core:AuthUser?, relation(onDelete=Cascade)`
  - Composite btree index `quick_phrase_auth_user_sort_idx` on `(authUserId, sortOrder)`
  - Composite btree index `quick_phrase_auth_user_category_idx` on `(authUserId, category)`
- **Validation constraints:**
  - `label`: trimmed, `1..60` chars
  - `phraseText`: trimmed, `1..300` chars
  - `category`: trimmed lowercase slug, `1..32` chars (default `'general'`)
  - `locale`: valid BCP-47 tag, max `16` chars (default `'en'`)
  - `sortOrder`: integer `>= 0` (default `0`)
  - `isFavorite`: `bool` (default `false`)
  - Proposed per-user cap: `100` saved phrases (server-enforced to prevent abuse)
  - `createdAt`, `updatedAt`: server-controlled UTC
- **Ordering:** `isFavorite DESC`, `sortOrder ASC`, `id ASC`
- **CRUD & ownership rules (`requireLogin => true`):**
  - `listMyPhrases({String? category})` — returns only rows where `authUserId == sessionUserId`.
  - `createPhrase(QuickPhraseInput input)` — ignores client `id`/`authUserId`/timestamps; enforces per-user cap.
  - `updatePhrase(int id, QuickPhraseInput input)` — verifies row exists and belongs to `sessionUserId` (returns typed not-found/unauthorized error otherwise).
  - `deletePhrase(int id)` — verifies ownership before deleting; never allows cross-user delete.
- **Guest / offline behavior:** Member 4 provides built-in starter phrases locally on-device; guest edits remain local-only until signed in.
- **Excluded data:** Short user-authored phrases only — no transcripts or audio recordings.
- **Migration tag:** `20261219100158768-preferences-and-quick-phrases` *(applied to local dev DB)*
- **Status:** Schema & Migration Implemented (Endpoints pending Stage 5.4)

## 4. Local-First & Excluded Feature Data

| Module | Data Category | Persistence Rule |
| --- | --- | --- |
| **Member 2** (Blind & Visual Assistance) | Camera frames, detections, OCR text | Ephemeral on-device memory only (no PostgreSQL table) |
| **Member 3** (Deaf & Sign Communication) | Audio streams, live captions, transcripts, sign animations | Ephemeral on-device; animations bundled locally under `assets/avatar/` and `assets/sign_animations/` (no PostgreSQL table) |
| **Member 4** (Environmental & Accessibility) | GPS/location, weather, motion sensor streams | Ephemeral on-device only — **no precise location history table** |
| **Member 4** (Environmental & Accessibility) | Visual schedules | **Local-first** on-device storage unless cloud sync is explicitly approved later |

## 5. Deferred Tables (Out of MVP)

- **`device_registration`** — Deferred unless remote push notifications are approved.
- **`user_emergency_contact`** — Deferred unless an opted-in SOS feature requires cloud-synced contacts.
- **Custom user profile table** — Not needed; reuse `serverpod_auth_core_profile` (optionally expose `UserProfileEditBaseEndpoint` post-MVP).
