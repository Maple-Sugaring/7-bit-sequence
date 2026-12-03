# Service layer

[Backend reference](README.md) · [Data flow](../../docs/architecture.md) · [HTTP API](api.md)

`src/services/` is for use cases that are more than one SQL statement, or that call Google or OpenWeather. Routes stay thin: parse, authorize, call, respond.

## `authService`

`resolveGoogleUser(profile)`

1. Rejects emails outside `ALLOWED_EMAIL_DOMAINS`.
2. Finds the user by `google_sub`.
3. If that misses, finds an invite by email and links `google_sub`, filling blank names from Google.
4. Refuses inactive or expired accounts with `ACCOUNT_EXPIRED`.
5. Unknown emails get `NOT_PROVISIONED`. There is no self-signup.

`loadSessionUser` re-reads the user on every authenticated request so a deactivated account stops working before the JWT expires.

## `sessionService`

Issues hashed refresh credentials in PostgreSQL alongside short-lived access JWTs. Refresh rotates the token. Logout can revoke one session or all sessions. See [HTTP auth](api.md#auth).

## `collectionsService`

Writes a tree's reading, collection log and journal entry and resolves collection alerts in one transaction. `Client_Ref` makes retries safe. See [collection payloads](api.md#collection).

## `metricsService`

`listMetrics` is a cached read.

`createMetric` validates with `business/validation.js`, confirms the node exists, inserts the row with the session user id, then `deriveAlerts`. Alert failures are logged and do not roll back the reading.

`updateMetric` re-validates the merged row. `NodeID` is not writable. It checks the revision, records the reason and editor, increments the revision, and appends an audit event.

`listMetrics` returns raw rows and hourly aggregates merged newest first, read in one repeatable-read snapshot so concurrent compaction cannot duplicate samples. `rollupMetrics` returns weighted averages per local period over both, keeping the two occurrences of a fall-back hour separate.

## `metricRetention` (BRU-007)

`runRetention({ trigger, userId, dryRun, now })` folds eligible sensor readings older than the cutoff into `metric_aggregates`. Housekeeping runs it 5 minutes after boot and then every 6 hours. Admins can also start it with `POST /metrics/retention/run`.

- **One run at a time.** The job takes the `pg_try_advisory_lock` on a dedicated connection. A second replica or request gets `skipped` (HTTP 409) and does not wait.
- **Atomic per day.** Each UTC day is one statement, `with moved as (delete … returning …) insert … on conflict do update`, so the delete and the aggregate write commit together or not at all. Run progress is updated in the same transaction.
- **Idempotent.** A re-run finds nothing eligible and does nothing. Late rows for an hour that is already compacted are added into that hour's counts, sums, minimums and maximums.
- **Recovers from interruption.** A run still marked `running` when the lock is free was cut off. The next run marks it `interrupted` and continues from the first day that was not committed.
- **Cache.** The `metrics:` and `dashboard:` namespaces are cleared when any rows moved.

`storageReport()` returns the policy, row counts (raw, manual, corrected, eligible, aggregated, readings represented), `pg_total_relation_size` of both tables, `Estimated_Bytes_Saved` and `Compression_Ratio`. The saving is an estimate: (readings compacted × current raw bytes per row) − aggregate bytes. It is `null` when the raw table is empty, because there is no row to measure.

## `ingestService`

`ingestReadings` is the Raspberry Pi path. It resolves `Gateway_Code`, stamps `gateway.last_ping`, then stores each sample through `createMetric` with a null user id. The node's bucket is filled in from `buckets`. The same node and `Recorded_At` returns the existing metric instead of inserting. Battery, RSSI, and `last_seen` update on the node; status becomes online unless the node is in maintenance. A sample for an unknown node, or a node on another gateway, is listed in `Rejected` and does not fail the rest of the batch. Domain checks are the same `validateReading` rules as a manual entry, except temperature is forced null. Air temperature comes from OpenWeather, not the node. A sample older than the raw retention cutoff is rejected, because its hour may already be compacted.

## `weatherService`

`getDaily` returns historic `sap_daily` rows and the station note.

`getCompare` returns one series per tracked tree for a calendar year. Sugar Woods draws from this.

`getLive` calls OpenWeather current and 5-day forecast for each campus coordinate in `business/sites.js`, then keeps one campus reading because the buildings are close. Results are cached in memory for 10 minutes.

On each refresh it may insert alerts:

- Sap Run, when freeze-thaw flow is new or clearly stronger than the last snapshot (`business/sapFlow.js`).
- Extreme Cold, Hard Freeze, High Wind, Heavy Precipitation, Ice Storm (`harshWeather`).

An alert type that is already open is not inserted again.

## `historicWeather`

On boot, if `weather_days` is empty, reads `data/historic-weather.json` and inserts it, then builds `sap_daily` with `modelSapRows`. Flow uses the freeze-thaw model plus a stable per-tree factor and a small site offset. Weight accumulates until it hits the liquid cap, or the higher ice cap when the day never really thaws. The JSON is the sugaring-season daily rollup (15 Jan–30 Apr) of the NOAA station closest to Rochester in the class archive.

## `calendarService`

Uses the stored refresh token to call Google Calendar v3.

- `availabilityFor` posts free/busy on `primary` and returns suggested two-hour windows for the next week in `America/New_York` (`business/availability.js`).
- `syncSignup`, `syncWithdraw`, `syncSlotChange`, `syncSlotDelete` create, patch, or delete events. Failures are warnings. A Google outage does not undo the shift.
- `backfillUserCalendar` copies upcoming claimed shifts after the user connects Calendar.

Admin assignment responds first, then starts `syncSignup` without awaiting it.

## Email (`mailService`, `notificationService`, `shiftNotifications`)

Mail goes through the Gmail API when `GMAIL_REFRESH_TOKEN` is set, sending as the `MAIL_FROM` Gmail account (about 500 recipients a day). Google signs that mail, so receivers accept it; Brevo can't sign for gmail.com, and a Gmail sender there bounces with a 554 reputation error. The token is that account's refresh token for `https://www.googleapis.com/auth/gmail.send`, minted once with the deployment's Google client; the OAuth consent screen must be published to production, or Google revokes it after 7 days. Without it, mail goes through Brevo's transactional API (`POST https://api.brevo.com/v3/smtp/email`, 300 a day on the free plan), which needs `BREVO_API_KEY` and a `MAIL_FROM` on a domain authenticated in Brevo. With neither, mail is off. Each recipient gets their own copy. Bodies live in `services/emailTemplates.js`, with times in `America/New_York`.

- Critical alerts: `notifyCriticalAlert` runs after `createAlert` for critical severity plus Full Bucket, Node Offline, Spoilage, and Tipped. Each channel is independent and turns on with its own settings:
  - Email (Gmail API or Brevo) to active, unexpired users with alert email on, plus `ALERT_EMAILS`.
  - SMTP email (`SMTP_URL`, `ALERT_FROM`) to `ALERT_EMAILS`, used only while that mail is off, so a deployment that predates Brevo keeps alerting after the upgrade.
  - Twilio SMS to `ALERT_SMS_TO` (FR-006), with or without email.

  A failing channel is logged and does not stop the others. Duplicate open alerts are already suppressed, so a node sitting full does not re-send.
- Escalation (FR-025): housekeeping calls `escalateStaleAlerts` every minute. An alert of those kinds still unresolved after `ALERT_ESCALATION_MINUTES` (default 30, `0` turns it off) is claimed in one `UPDATE … RETURNING` (`alerts.escalated_at`), so it escalates once. It goes out again marked `ESCALATED` to every active, unexpired admin even if they muted alert email, plus the usual recipients, `ALERT_EMAILS`, and SMS. A failed send is released for retry.
- Shifts: signup confirmation, admin assignment, removal, time or place change, and cancellation. Each responds first and sends without awaiting. Users with shift email off, or whose account is inactive or expired, are skipped. The assignment email only promises a reminder when the shift starts further out than `SHIFT_REMINDER_HOURS`.
- Reminders: housekeeping calls `sendShiftReminders` every 5 minutes. It claims assignments starting within `SHIFT_REMINDER_HOURS` (default 12) in one `UPDATE … RETURNING`, so each is sent once. Signups made inside the window are skipped since their confirmation just went out. A failed send is released for retry.
- Invites: `POST /users/invite` emails a sign-in link.

Failures are logged and never fail the request behind them.

## What stays out

`routes/collectionLogs.js`, `routes/journal.js`, `routes/alerts.js`, `routes/settings.js`, and most of `routes/schedule.js` call repositories directly. That is intentional: one table, one rule, no third-party call.
