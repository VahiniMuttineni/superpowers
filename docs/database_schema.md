# Database Schema — Samanvaya

## 1. Database Engine & Configuration

- **Engine:** PostgreSQL
- **ORM & Migrations:** Serverpod `4.2.0` (schema generated from `.spy.yaml` models with a `table:` key)
- **Local Development:** Embedded PostgreSQL configured via `dataPath: .serverpod/development/pgdata` in `samanvaya_server/config/development.yaml`
- **Tests:** Isolated embedded PostgreSQL configured via `dataPath: .serverpod/test/pgdata` and `port: 0` in `samanvaya_server/config/test.yaml`
- **Optional Docker Compose:** `samanvaya_server/docker-compose.yaml` provides PostgreSQL 16 and Redis templates if external containers are ever needed.

## 2. Existing Baseline Schema

The initial Serverpod migration (`20261219072944033`) creates only Serverpod's built-in framework, authentication, cloud storage, logging, health, and scheduling tables:

- **Auth Core & IDP:** `serverpod_auth_core_user`, `serverpod_auth_core_profile`, `serverpod_auth_core_profile_image`, `serverpod_auth_core_session`, `serverpod_auth_core_jwt_refresh_token`, and `serverpod_auth_idp_*` account/request/challenge tables.
- **Cloud Storage:** `serverpod_cloud_storage`, `serverpod_cloud_storage_direct_download`, `serverpod_cloud_storage_direct_upload`.
- **Operations & Runtime:** `serverpod_future_call`, `serverpod_future_call_claim`, `serverpod_health_connection_info`, `serverpod_health_metric`, `serverpod_log`, `serverpod_message_log`, `serverpod_method`, `serverpod_migrations`, `serverpod_query_log`, `serverpod_readwrite_test`, `serverpod_runtime_settings`, `serverpod_session_log`.

> Note: The starter `Greeting` model (`samanvaya_server/lib/src/greetings/greeting.spy.yaml`) is a serializable DTO without a `table:` key and does **not** create a database table.

## 3. Application Tables (Placeholder)

No Samanvaya feature tables have been defined yet.

When the team finalizes feature schemas, record each table here before creating Serverpod migrations:

| Table Name | Model File (`.spy.yaml`) | Owner Module | Description | Key Relations / Indexes |
| --- | --- | --- | --- | --- |
| _TBD_ | _TBD_ | _TBD_ | _TBD_ | _TBD_ |

### Schema Change Workflow

1. Define or update `.spy.yaml` models under `samanvaya_server/lib/src/`.
2. Coordinate schema changes with the team to avoid conflicting migrations.
3. Let the Serverpod runner regenerate code (or run `serverpod generate` only if no runner/MCP is available).
4. Create and apply migrations via Serverpod MCP (`create_migration`, `apply_migrations`) or Serverpod App Studio (Server menu).
5. Update this document and [Database Contracts](./database_contracts.md).
6. Never edit migration registry metadata manually.
