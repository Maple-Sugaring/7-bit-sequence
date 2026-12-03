# Backend

[Docs index](README.md) · [HTTP API](../Maple-Sugar-BE/docs/api.md) · [Schema](../Maple-Sugar-BE/docs/ddl.md) · [Tests](../Maple-Sugar-BE/docs/testing.md)

This Express 5 API uses PostgreSQL for durable state, optional Redis for caching, Zod for request validation, and Pino for structured logs.

| Source | Responsibility |
| --- | --- |
| [server.js](../Maple-Sugar-BE/src/server.js) and [app.js](../Maple-Sugar-BE/src/app.js) | Process startup and shutdown, Express middleware and route mounts. |
| [routes](../Maple-Sugar-BE/src/routes) and [middleware](../Maple-Sugar-BE/src/middleware) | Input validation, session checks, capability gates and error responses. |
| [services](../Maple-Sugar-BE/src/services) | Ingest, collections, sessions, notifications, scheduling, retention and other multi-step work. |
| [business](../Maple-Sugar-BE/src/business) | Pure domain rules for thresholds, permissions, calibration, retention and scheduling. |
| [repositories](../Maple-Sugar-BE/src/repositories) | SQL and row mapping for the API contract. |
| [db](../Maple-Sugar-BE/src/db) and [migrations](../Maple-Sugar-BE/migrations) | Connection pool, transactions, startup migrations and legacy seed cleanup. |

At startup the API applies pending migrations, clears legacy seed rows, promotes bootstrap admins, ensures historic weather, connects the optional cache, and starts serving traffic and running housekeeping. See [background work](architecture.md#background-work) and [configuration](configuration.md).

## Live and Test data

The admin site setting exposes **Production Mode** (`production`) and **Test Mode** (`test`). The setting is shared by API users of that deployment. The active mode selects scoped records for field views and user-entered data, including readings, alerts and collection history. Test mode includes seeded demo devices and history. New gateway readings and offline collection submissions use the active mode when first saved. Duplicate retries keep the original record and mode. Roles and user accounts belong to the deployment across modes.

Start with the [data mode routes](../Maple-Sugar-BE/src/routes/settings.js) and [mode migration](../Maple-Sugar-BE/migrations/021_site_data_mode.sql). Later [demo fixtures](../Maple-Sugar-BE/migrations/024_test_demo_data.sql) and [history](../Maple-Sugar-BE/migrations/025_alpha_demo_history.sql) extend that setup. Browser mock mode is configured independently in the [frontend](frontend.md#data-modes).

## Persistence and cache

- The API keys Redis entries by namespace and invalidates affected namespaces on writes. With Redis unavailable, reads fall back to PostgreSQL.
- PostgreSQL outages during gateway ingest can spool a batch to `Maple-Sugar-BE/data/ingest-buffer.jsonl` for replay. The checked-in Compose configurations persist PostgreSQL in a volume. The API spool lives in the API container filesystem.
- The retention job folds old sensor rows into hourly aggregates. Manual and corrected readings stay raw. See the [aggregate schema](../Maple-Sugar-BE/docs/ddl.md#retention-and-aggregation-bru-007-migration-018) and [metrics contract](../Maple-Sugar-BE/docs/api.md#metrics).

## Alerts and device health

Ingest and manual readings can derive bucket alerts. Weather, the node watcher, calibration faults, and user flags can also create alerts. Device recovery and lifecycle records are available to administrators under Admin. The Deploy page handles provisioning and calibration. See [hardware diagnostics](troubleshooting.md#hardware-radio-and-pi) and the [notification service reference](../Maple-Sugar-BE/docs/services.md#email-mailservice-notificationservice-shiftnotifications).
