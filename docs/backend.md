# Backend

[Docs index](README.md) · [HTTP API](../Maple-Sugar-BE/docs/api.md) · [Schema](../Maple-Sugar-BE/docs/ddl.md) · [Tests](../Maple-Sugar-BE/docs/testing.md)

This Express 5 API uses PostgreSQL for durable state, optional Redis for caching, Zod for request validation, and Pino for structured logs.

| Source | Responsibility |
| --- | --- |
| `server.js` | Boot order and graceful shutdown (SIGTERM/SIGINT, 10 s force-exit backstop). |
| `app.js` | Express assembly. Routes mounted at the root; `/health` before auth. |
| `config.js` | Reads and validates env once; throws with a list of problems on boot. |
| `routes/` | `auth`, `reference` (roles, gateways, buckets, guides), `nodes`, `metrics`, `ingest`, `alerts`, `collectionLogs`, `journal`, `schedule`, `weather`, `users`, `settings`; `schemas.js` holds the zod shapes. |
| `services/` | `authService`, `metricsService`, `ingestService`, `weatherService`, `historicWeather`, `calendarService`, `notificationService`, `nodeWatch`, `housekeeping`, `readingBuffer`. |
| `repositories/` | SQL, one file per table group; `mappers.js` converts rows to the JSON contract. |
| `business/` | Pure rules: `permissions`, `thresholds`, `validation`, `alerting`, `sapFlow`, `season`, `sites`, `availability`. |
| `auth/` | `jwt.js`, `googleOAuth.js`, `secrets.js` (AES-256-GCM for Google refresh tokens, key derived from `JWT_SECRET`). |
| `db/` | `pool.js`, `migrate.js` (forward-only, one transaction per file, tracked in `schema_migrations`), `clearSeed.js`. |
| `cache/` | Redis read-through, namespaces and TTLs. Optional. |
| `middleware/` | `authenticate.js` (`attachUser`, `requireAuth`, `requireCapability`, `requireAnyCapability`, `requireGateway`), `errorHandler.js`. |

Boot order: migrations, `clearSeededData`, promote bootstrap admins, load historic weather if empty, connect Redis, invalidate gateway/node caches, listen, start housekeeping.

## Seed data is cleared on every boot

`migrations/003_seed.sql` inserts a fixture bush, but `db/clearSeed.js` removes it on each API start: nodes with the baked-in fixture LoRa ids, fixture stands (`Hill Bottom`, `Rabbi House`, `Sugar Shack`, `North Ridge`), and fixture gateways (`GW-SHACK`, `GW-RELAY`, `GW-CHABAD`, `GW-BARN`). Roles, users, guides, and nodes or gateways created from Deploy (including `GW-ALUMNI`) are kept. Migrations `010_drop_seed_metrics.sql` and `011_drop_seed_alerts.sql` removed fixture metrics (those with a temperature) and the first eight fixture alerts. Migration `009_two_nodes.sql` marks only `NODE-001` and `NODE-002` as tracked.

## Alerts

Created by: metric derivation (`business/alerting.js`: Spoilage, Full Bucket, Tipped), weather (`weatherService`: Sap Run and harsh weather), node health (`nodeWatch`: Node Offline after 45 minutes, Missed Readings after two intervals), hardware faults from ingest, and manual flags (`POST /nodes/:id/flag`). An open alert of the same type on the same node is not duplicated.

Outbound notification (`notificationService.js`): critical alerts, plus Full Bucket, Node Offline, Spoilage, and Tipped, go out by SMTP email (`SMTP_URL`, `ALERT_FROM`, `ALERT_EMAILS`) and Twilio SMS (`TWILIO_*`, `ALERT_SMS_TO`). Both stay off until configured. Failures are logged, never thrown into the request. **TODO**: confirm how much of the email/SMS path has been tested against real SMTP and Twilio accounts (no live test found in the repo).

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
