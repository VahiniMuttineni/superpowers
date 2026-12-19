# Database Contracts — Samanvaya

This document tracks the agreed data ownership, access rules, constraints, and migration boundaries for PostgreSQL tables in Samanvaya.

## 1. Status

No Samanvaya feature-specific database contracts have been defined yet. Only Serverpod's baseline migration (`20261219072944033`) exists.

## 2. General Contract Rules

- **Single source of truth:** All table definitions live in `.spy.yaml` files inside `samanvaya_server/lib/src/`.
- **Single migration owner per change:** Coordinate before creating migrations so two branches do not generate conflicting migration timestamps.
- **No direct table coupling across unrelated features:** If one module needs data owned by another, define an explicit Serverpod endpoint or agreed service interface.
- **Preserve Serverpod system & auth tables:** Do not alter `serverpod_auth_*` or `serverpod_*` framework tables manually.
- **User-scoped data:** For multi-user features, store references to authenticated user IDs from Serverpod's built-in auth system rather than inventing a separate user table.
- **Do not commit secrets:** Database passwords remain in `samanvaya_server/config/passwords.yaml` (gitignored).

## 3. Contract Template (Copy per Feature Table)

```markdown
### <Table Name>
- **Owner:** Member X (`features/<module>/`)
- **Model file:** `samanvaya_server/lib/src/<path>/<model>.spy.yaml`
- **Purpose:** <brief description>
- **Primary / unique constraints:** <TBD>
- **Foreign keys & delete behavior:** <TBD>
- **Allowed read/write operations:** <TBD>
- **Authentication / ownership check:** <TBD>
- **Migration tag:** <TBD>
- **Status:** Draft | Agreed | Implemented
```

## 4. Feature Database Contracts (Placeholder)

### Member 2 Module
- _TBD — add agreed table contracts before creating migrations._

### Member 3 Module
- _TBD — add agreed table contracts before creating migrations._

### Member 4 Module
- _TBD — add agreed table contracts before creating migrations._
