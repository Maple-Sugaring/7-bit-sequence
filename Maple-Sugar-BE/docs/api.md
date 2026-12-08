# HTTP API

[Backend reference](README.md) · [Request flow](../../docs/architecture.md#request-path) · [Roles](../../docs/roles-and-logins.md)

Paths below are what Express sees. From a browser behind nginx, prefix them with `/api`.

The `maple_session` cookie carries the access JWT, and `maple_refresh` renews it. Send cookies (`credentials: 'include'`). A bearer token in `Authorization` is also accepted. Responses are JSON. Errors are:

```json
{ "message": "…", "code": "VALIDATION", "details": { "Field": "…" } }
```

| HTTP | `code` | When |
| --- | --- | --- |
| 200 | `OK` | Action was completed successfully. |
| 401 | `BAD_CREDENTIALS` | No session, or Google rejected the code. |
| 403 | `FORBIDDEN` | The user does not have the authority to do this action. |
| 403 | `NOT_PROVISIONED` | Google account has no invite. |
| 403 | `ACCOUNT_EXPIRED` | Inactive or past `account_expiry`. |
| 403 | `EMAIL_UNVERIFIED` | Google email is not verified. |
| 404 | `NOT_FOUND` | Requested information or data was not found. |
| 409 | `CALENDAR_REQUIRED` | Shift time needs a Calendar connection. |
| 422 | `VALIDATION` | Zod or a domain rule. `details` is keyed by field. |
| 500 | `INTERNAL_SERVER_ERROR` | The application is down and not able to process the request. |
| 502 | `OAUTH_FAILED`, `WEATHER_FAILED` | Google or OpenWeather failed. |
| 503 | | `/health` when Postgres is down. |
| 503 | `UNAVAILABLE` | `POST /ingest` when `GATEWAY_INGEST_TOKEN` is unset. |

Zod runs in `routes/schemas.js` before a handler uses the body.

## Roles

| Role | Can |
| --- | --- |
| Admin | Every capability, including creating users and shift assignment. |
| Student | Dashboard, Sugar Woods, export, record, alerts, schedule, claim shifts, flag a node. |
| MSS | Dashboard, Sugar Woods, export, guides, and device deployment. |

The check is `requireCapability` / `requireAnyCapability` in `middleware/authenticate.js`. The UI hides buttons with the same matrix; the API is the control.

## Auth

| Method | Path | Auth | |
| --- | --- | --- | --- |
| GET | `/auth/google` | Public | Redirects to Google for sign-in and Calendar consent. |
| GET | `/auth/google/callback` | Public | Sets access and refresh cookies. Saves the encrypted Calendar token when granted. |
| GET | `/auth/google/calendar` | Session | Calendar reauthorization using the same callback. |
| DELETE | `/auth/calendar` | Session | Drops the refresh token. |
| GET | `/auth/session` | Public | `null` when signed out, otherwise `{ token, user }`. |
| POST | `/auth/refresh` | Refresh cookie | Rotates the refresh token and issues a new access JWT. |
| POST | `/auth/logout` | Public | Revokes the presented refresh session and clears cookies. |
| POST | `/auth/logout-all` | Session | Revokes all refresh sessions for this user. |

There is no password login. An admin must invite the email first. Allowed domains come from `ALLOWED_EMAIL_DOMAINS`.

Register `{PUBLIC_API_URL}/auth/google/callback` with Google. See [configuration](../../docs/configuration.md#api).

## Health and reference

| Method | Path | Auth | |
| --- | --- | --- | --- |
| GET | `/health` | Public | `{ status, database, cache, uptimeSeconds }`. |
| GET | `/roles` | Session | |
| GET | `/gateways` | Dashboard or nodes | |
| POST | `/gateways` | Deploy nodes | `{ Gateway_Code, Gateway_Name, Notes?, Latitude?, Longitude? }`. |
| PATCH | `/gateways/:id` | Deploy nodes | Any of `Gateway_Code`, `Gateway_Name`, `Notes`, `Latitude`, `Longitude`. Send `null` coordinates (both) to clear the location. A duplicate code is a 422. Changing the code means changing `GATEWAY_CODE` on the Pi. |
| DELETE | `/gateways/:id` | Deploy nodes | 204. Its nodes stay deployed with no gateway. |
| GET | `/buckets` | Dashboard or data table | |
| GET | `/guides` | Guides | |

## Nodes

| Method | Path | Auth | |
| --- | --- | --- | --- |
| GET | `/nodes` | Dashboard or nodes | All nodes. |
| GET | `/nodes/board` | Dashboard or nodes | The tracked taps with latest reading and bucket. `Sugar_Percent` and `Sugar_Measured_At` are the last sugar a student tested on that tree this sap season (null if none), not the newest row's value. Sensor rows carry no sugar. |
| GET | `/nodes/:id` | Dashboard or nodes | |
| POST | `/nodes` | Deploy nodes | Register a tree and its bucket. |
| PATCH | `/nodes/:id/details` | Deploy nodes | Update provisioning details and location. |
| DELETE | `/nodes/:id` | Deploy nodes | Remove a deployed node. |
| POST | `/nodes/:id/tap` | Deploy nodes | Record a tap or untap. |
| GET | `/nodes/lifecycle` | Admin | List sensor lifecycle records. |
| POST | `/nodes/:id/lifecycle` | Admin | Record a sensor lifecycle event. |
| PATCH | `/nodes/:id` | Admin | Name, stand, status, battery, location. |
| POST | `/nodes/:id/flag` | Flag node | `{ type, description }` creates an alert. |
| POST | `/nodes/:id/actions` | Session, then a finer check | `{ Action, Notes }`. |
| PATCH | `/nodes/:id/interval` | Deploy nodes | `{ Report_Interval_Seconds }` from 10 to 86400 (or the older `{ Report_Interval_Minutes }`, 1 to 1440). The node picks it up on its next packet. |
| GET | `/nodes/:id/calibration` | Deploy nodes | `{ NodeID, Report_Interval_Seconds, Command, Last_Calibration, Last_Scale, Live }`. `Command` is the newest calibration request; `Last_Calibration` the newest successful test-weight one; `Last_Scale` the newest command the node acked with its counts per pound (a tare's ack carries it too). `Live` is `{ Weight, Recorded_At, Last_Seen, Fault }`: the newest stored weight, the node's last packet, and the fault it is reporting (`{ Code, Description, Since }` with `Code` one of `load-cell`, `unstable`, `reversed`, `untared`, or null). |
| POST | `/nodes/:id/calibration` | Deploy nodes | `{ Action: "tare" }` or `{ Action: "calibrate", Pounds }` (0.5 to 400). 202 with the queued command. Replaces a request still waiting. |
| DELETE | `/nodes/:id/calibration` | Deploy nodes | Cancels the waiting command so the next ingest reply no longer carries it. 200 with the node's latest command: the cancelled one, or the settled one when the node answered first. A node that already heard the downlink may still apply it. |

A calibration command has `CommandID`, `Action`, `Pounds`, `Status` (`pending` → `sent` → `done` or `failed`, or `cancelled` when replaced or cancelled), `Counts_Per_Lb` (what the node reported), and the times. It reaches the node through the ingest reply below. See [hardware calibration](../../docs/hardware.md#calibration-from-the-app).

`Action`:

- `collect` requires record-data. Writes a metric at tare, a journal line, and resolves open Full Bucket and Collection Needed alerts on that node.
- `maintenance` sets `status_code` 3. `online` sets it to 1. Either needs flag-node or admin.

## Metrics

| Method | Path | Auth | |
| --- | --- | --- | --- |
| GET | `/metrics` | Dashboard or data table | Query: `nodeId`, `season`, `from`, `to`, `aggregates` (default `true`). |
| GET | `/metrics/rollup` | Dashboard or data table | Weighted averages per local period. Query: `nodeId`, `season`, `from`, `to`, `interval` (`hour`, `day` (default), `week`, `month`), `timeZone` (IANA, default `America/New_York`). |
| GET | `/metrics/retention` | Edit (admin) | Retention policy, raw and aggregate row counts, table sizes, estimated bytes saved, the last 10 runs. |
| POST | `/metrics/retention/run` | Edit (admin) | Runs the retention job now. Body `{ "dryRun": true }` reports `Rows_Eligible` and `Periods_Affected` and changes nothing. 409 `RETENTION_BUSY` while another run holds the lock, 409 `RETENTION_DISABLED` when retention is off. |
| POST | `/metrics` | Record | Manual reading. `Recorded_By` is the session, not the body. |
| PATCH | `/metrics/:id` | Session with `Can_Overwrite_Measurements` | Uses `Expected_Revision` and `Correction_Reason`, preserves `NodeID`, stamps correction metadata, and records an audit event. A stale revision returns 409 `STALE_MEASUREMENT`. |

Body fields: `NodeID`, `BucketID`, `Recorded_At`, `Weight`, `Temperature`, `Sugar_Percent`, `Weather_Conditions`, `Ice_Present`.

Every row also has `Corrected_At`, `Corrected_By_UserID` and `Aggregated`.

### Compacted periods (BRU-007)

After `METRICS_RAW_RETENTION_DAYS` (400 by default), sensor readings are folded into hourly aggregates. `GET /metrics` still returns those periods, so season comparisons and exports keep working. Each one comes back as one row per node, bucket and UTC hour:

```json
{
  "MetricID": null, "NodeID": 1, "BucketID": 1,
  "Recorded_At": "2025-03-20T13:00:00.000Z",
  "Weight": 20, "Temperature": null, "Sugar_Percent": 2, "Ice_Present": false,
  "Aggregated": true,
  "Aggregate": {
    "AggregateID": 77, "Period_Start": "2025-03-20T13:00:00.000Z", "Period_End": "2025-03-20T14:00:00.000Z",
    "Period_Seconds": 3600, "Sample_Count": 3,
    "First_Recorded_At": "...", "Last_Recorded_At": "...", "Ice_Present_Count": 0,
    "Counts": { "Weight": 3, "Temperature": 0, "Sugar_Percent": 1, "Sap_Flow_Rate_Lph": 0 },
    "Min": { "Weight": 10, "...": null }, "Max": { "Weight": 30, "...": null },
    "Averaging": "arithmetic mean of the readings in the period", "Compacted_At": "...", "Run_ID": 4
  }
}
```

The field values are the means of the readings in that hour. A field no reading in the hour had is `null` and its count is 0. The value is never 0. `from`, `to` and `season` match an aggregate on its `Period_Start`, the same way a raw row matches on `Recorded_At`. An hour that starts before `from` is left out, even if it ends after `from`. An aggregate has no `MetricID`, so it cannot be PATCHed.

When you average rows from `GET /metrics` yourself, weight each row by `Aggregate.Counts[field]`, or by 1 for a raw row. A plain mean of the rows gives an hour of 3 readings the same weight as an hour of 60. `/metrics/rollup` already does this weighting. Each rollup period returns `Reading_Count`, `Raw_Count`, `Aggregated_Count`, and per-field `Counts`, `Average`, `Min` and `Max`. Periods with no readings are left out, not returned as zeros. `Period_Start` and `Period_End` are UTC instants for the local period boundaries, so a 23-hour DST day stays 23 hours.

The ingest endpoint rejects a sample older than the raw window: `Rejected` gets a message, and `details.Recorded_At` names the cutoff. That hour may already be compacted, and a resend could not be recognised as a duplicate there.

## Sensor ingest

| Method | Path | Auth | |
| --- | --- | --- | --- |
| POST | `/ingest` | Gateway token | Raspberry Pi push. Not a user session. |

Send `X-Gateway-Token: <GATEWAY_INGEST_TOKEN>`. `Authorization: Bearer` or `Authorization: Gateway` with the same secret also works. A session cookie is ignored. A missing or wrong token is 401 `BAD_CREDENTIALS`. If the env var is unset the route answers 503 and stores nothing.

`Weight` is gross pounds, bucket included. `Recorded_At` is the sample time on the Pi. Posting the same node and timestamp again returns the existing row (`Duplicate: true`, HTTP 200) so a retry does not insert a second reading. `recorded_by_user_id` stays null.

Name the gateway with `Gateway_Code` (`GW-ALUMNI`, `GW-CHABAD`, `GW-BARN`). Name each node with `Node_Code`, `LoRa_Device_ID`, or `NodeID`. A node that belongs to a different Pi is rejected. Optional fields: `Sugar_Percent`, `Weather_Conditions`, `Ice_Present`, `Battery_Percent` (0–100), `Signal_Rssi`.

Air temperature is not accepted here. It comes from OpenWeather. A `Temperature` field on the body is ignored, and the stored row leaves temperature null.

One reading may be the body itself, or several may sit in `Readings` (at most 32). A body that fails shape checks (missing node or time, or neither weight nor a supported fault) is 422 and stores nothing. A reading that names an unknown node, a node on another Pi, or a weight the bucket rules reject is listed in `Rejected` and does not drop the rest of the batch. HTTP 201 when at least one new row was stored, 200 for accepted repeats or fault-only packets, 422 when no reading is accepted. A batch spooled during a PostgreSQL outage returns 202 and `Buffered: true`. Success bodies include `Accepted` and `Rejected`. The bucket on that tree is attached server-side.

Each `Accepted` item carries `Desired_Interval_Seconds` (the node's configured interval) and, while a calibration is waiting, `Command: { Command_Id, Action: "TARE" | "CAL", Pounds }` for the Pi to radio to the node. A reading (weight or fault) may carry `Command_Id`, `Command_Ok` (0/1 or boolean), and `Counts_Per_Lb`; a matching id settles that command, and it is not sent again.

A stored reading updates the node's `last_seen`, battery, and RSSI, and marks the node online unless it is in maintenance. The gateway's `last_ping` is set and its status becomes Online. The same alert rules as `POST /metrics` run for a new row.

```json
{
  "Gateway_Code": "GW-ALUMNI",
  "Readings": [
    {
      "Node_Code": "NODE-001",
      "Recorded_At": "2026-03-02T14:00:00.000Z",
      "Weight": 14.2,
      "Battery_Percent": 88,
      "Signal_Rssi": -74
    }
  ]
}
```

The validation limits are 5 gallons for liquid and 6 gallons with ice, plus the gross-weight allowance. See [thresholds](business.md#thresholdsjs). A full net weight raises a Full Bucket alert. Weight far below tare raises Tipped. Spoilage still requires a temperature on the reading, which an ingest row does not have.

## Alerts

| Method | Path | Auth | |
| --- | --- | --- | --- |
| GET | `/alerts` | Dashboard or alerts | Query `resolved=true\|false`. |
| PATCH | `/alerts/:id` | Resolve | `{ Is_Resolved }`. |

## Collection

| Method | Path | Auth | |
| --- | --- | --- | --- |
| POST | `/collections` | Record | One collection, saved as a unit. See below. |
| GET | `/collection-logs` | Dashboard or data table | Query `season`, `from`, `to`. |
| POST | `/collection-logs` | Record | Volume emptied. The collection form no longer uses this; `/collections` writes the log. |
| GET | `/journal` | Record | Own entries. Admins see every entry. |
| POST | `/journal` | Record | `{ Title, Process_Notes, NodeID, BucketID, Collected_At, Weight, Sugar_Percent, Ice_Present }`. |

### `POST /collections`

The collection form's save. Body:

```json
{
  "NodeID": 1,
  "Weight": 40,
  "Sugar_Percent": null,
  "Ice_Present": false,
  "Collected_At": "2026-03-02T14:00:00.000Z",
  "Notes": "Lid was frozen.",
  "Round_Label": "Morning round",
  "Client_Ref": "7d1f0c5e-3b4a-4c6e-9a8d-0f1e2d3c4b5a"
}
```

- `Weight` is required, in gross pounds off the scale. Volume is the net weight (the tree's bucket tare comes off) divided by 8.34 lb per gallon.
- Ice: with `Ice_Present: true` the form has the student remove the ice and reweigh. `Weight` is then the after-ice weight (the sap weight that volume comes from) and `Weight_Before_Ice` the first weight with the ice in. `Weight_Before_Ice` is rejected without `Ice_Present`, and `Weight` must be less than it. An ice entry without `Weight_Before_Ice` is still accepted, for entries queued by older app versions. The journal entry returns it as `Weight_Before_Ice_Lb`.
- Ice without a reweigh: the steps end with turning the node off and on, so it sends a fresh reading the form fills in. If none arrives within a minute, or the student saves first, the form sends the last reading as `Weight` with `Ice_Not_Reweighed: true` and no `Weight_Before_Ice`. The flag is rejected without `Ice_Present` or alongside `Weight_Before_Ice`, and is returned as `Ice_Not_Reweighed` on the entry and the log.
- `Sugar_Percent` is optional and null unless the student tested the sap. Nothing is estimated or carried over server-side.
- The bucket comes from the tree, never from the body.
- One transaction writes a `metrics` reading, a `collection_logs` row, and a `collection_journal` entry, then resolves the tree's open Full Bucket and Collection Needed alerts. If any write fails, none are kept.
- `Client_Ref` (UUID) makes a retry safe. The same reference returns `200` with the entry already stored and `"Duplicate": true`, including when several uploads race. A new collection returns `201`.
- Response: `{ Entry, Log, Duplicate }`. `Entry` is the journal shape, with `Round_Label`. `422` carries field-keyed `details` (`Weight`, `Weight_Before_Ice`, `Ice_Not_Reweighed`, `Sugar_Percent`, `Collected_At`).

## Schedule

| Method | Path | Auth | |
| --- | --- | --- | --- |
| GET | `/schedule/slots` | View schedule | Query `from`, `to`. Open tasks with no start are included. |
| POST | `/schedule/slots` | Manage schedule | Assign a student. See body below. |
| PATCH | `/schedule/slots/:id` | Manage | Task, stand, times, capacity, `Is_Complete`. |
| DELETE | `/schedule/slots/:id` | Manage | Removes Calendar events for assignees. |
| GET | `/schedule/availability` | View schedule | Free two-hour windows from Google free/busy. 409 if Calendar is not connected. |
| POST | `/schedule/slots/:id/claim-time` | Claim | `{ Starts_At, Ends_At }`. Choose a current suggested window. The route rechecks Google free/busy before saving. |
| POST | `/schedule/slots/:id/signup` | Claim | Body `{ userId }` optional. Students can only sign themselves up. The slot must already have times. |
| POST | `/schedule/slots/:id/withdraw` | Claim | |

`POST /schedule/slots` body:

```json
{
  "Task": "Sap Collection",
  "UserID": 4,
  "BucketIDs": [1, 7],
  "Starts_At": "2026-03-02T14:00:00.000Z",
  "Ends_At": "2026-03-02T16:00:00.000Z",
  "Notes": "Bring a spare lid"
}
```

A full-bucket alert is not required. The student is signed up immediately. The API attempts Calendar sync after saving the assignment and before responding. Sync failures are logged without rolling back the assignment. Overlap with another shift for that student rolls the new slot back.

## Weather

| Method | Path | Auth | |
| --- | --- | --- | --- |
| GET | `/weather/live` | Dashboard | OpenWeather for the campus. One reading; the three buildings share it. Also raises sap-run and harsh-weather alerts. |
| GET | `/weather/daily` | Dashboard | Query `year`, `nodeId`. Historic daily series. |
| GET | `/weather/compare` | Data table | Query `year`. Per-tree points for Sugar Woods. |

Live weather needs `OPENWEATHER_API_KEY`. Without it the route returns `{ Configured: false, Message }`.

Harsh alerts: Extreme Cold (low at or below 0°F), Hard Freeze (day stays at or below 20°F), High Wind (25 mph, critical at 40), Heavy Precipitation (half an inch), Ice Storm (ice, freezing rain, or sleet in the description).

## Users and settings

| Method | Path | Auth | |
| --- | --- | --- | --- |
| GET | `/users` | Admin | |
| POST | `/users/invite` | Admin | `{ email, roleId, firstName, lastName, accountExpiry }`. Duplicate email is 422. |
| PATCH | `/users/:id` | Admin | Role, names, email, `Is_Active`, `Account_Expiry` (ISO time, or null for no end). An admin cannot demote or deactivate themselves. |
| DELETE | `/users/:id` | Admin | Cannot delete yourself. |
| GET | `/profile` | Session | Own profile and preferences. |
| PATCH | `/profile` | Session | Update names, pronouns and email preferences. |
| POST | `/notifications/test` | Admin | Send a test email through the configured provider. |
| GET | `/audit-events` | Admin | Page through audit records with `before` and `limit`. |
| GET | `/settings/data-mode` | Dashboard | Return the site's `production` or `test` mode. |
| PATCH | `/settings/data-mode` | Admin | Set `{ mode }` for the deployment. |
| GET | `/settings` | Dashboard | `{ Report_Interval_Seconds, Report_Interval_Minutes }`. |
| PATCH | `/settings` | Admin | `{ Report_Interval_Seconds }` from 10 to 86400, or `{ Report_Interval_Minutes }` from 1 to 1440. Copied onto every node. |

`accountExpiry` / `Account_Expiry` is a timestamp, not a date. Existing date-only values were stored as 11:59pm Eastern on that day.

## JSON names

Repositories return the names in `repositories/mappers.js`: `UserID`, `Node_Name`, `Starts_At`, `Ice_Present`, and so on. Do not rename them in SQL and forget the mapper; the UI reads these keys.
