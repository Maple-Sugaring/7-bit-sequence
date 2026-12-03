# Business layer

[Backend reference](README.md) · [Role matrix](../../docs/roles-and-logins.md#roles) · [Frontend rules](../../docs/frontend.md)

`src/business/` is pure domain code. It does not import Express, `pg`, or Google. The React app keeps parallel copies of the numbers that the UI must judge without a round trip (`permissions`, sugar bands, bucket capacity). If a constant changes, change both.

## `permissions.js`

Roles: Admin, Student, and MSS, keyed by `roles.id` 1, 2, and 3.

Admins provision accounts and manage shifts and device recovery. Students can record data, see alerts, and claim shifts directly. MSS members can review and export readings and use Deploy. A user can authenticate when their account is active and their optional expiry timestamp is still valid. See [roles and logins](../../docs/roles-and-logins.md).

## `season.js`

`seasonOf`: UTC month >= July belongs to the next calendar year. Matches SQL `sap_season()`.

## `thresholds.js`

| Constant | Value | Meaning |
| --- | --- | --- |
| `SPOILAGE_THRESHOLD_F` | 40 | Heat where raw sap spoils if it stays there. |
| `SAFE_THRESHOLD_F` | 34 | Effectively cold storage. |
| `CRITICAL_EXPOSURE_HOURS` | 4 | Hours above 40°F before a Spoilage alert. |
| `FINISHED_SUGAR_PERCENT` | 66.9 | Finished syrup. |
| `RAW_SAP_MIN_PERCENT` / `MAX` | 0.5 / 12 | Reject outside this. |
| `BUCKET_CAPACITY_GALLONS` | 5 | Liquid line. |
| `ICE_CAPACITY_GALLONS` | 6 | Allowed when `Ice_Present` is set. |
| `LB_PER_GALLON` | 8.34 | |
| `FULL_MARGIN_LB` | 10 | Net weight within this of the liquid line counts as full. |
| `MIN_TEMPERATURE_F` / `MAX` | -30 / 90 | Reject outside this on a manual reading. |
| `LOW_BATTERY_PERCENT` | 20 | |

`BUCKET_CAPACITY_LB` is `5 * 8.34` (41.7 lb net).

## `validation.js`

`validateReading` returns `{ errors, isValid }`. Errors block the write. The UI may also show warnings (typical sugar band); the API does not reject those.

Weight is gross pounds. Without ice, weight above the liquid cap plus 8 lb is rejected. With ice, the ceiling is the 6 gallon cap plus 8 lb. Sugar must fall between 0.5% and 12%. Readings cannot be timestamped in the future (one minute of clock skew is allowed).

`validateCollectionLog` requires a node, a bucket, and a positive volume.

## `alerting.js`

`deriveAlerts({ reading, history, tareWeight })` returns alert candidates. It does not write them.

- Spoilage: temperature above 40°F and `hoursAboveThreshold` of the recent history is at least 4 hours. A single warm afternoon does not alert.
- Full Bucket occurs when net weight is within 10 lb of the 41.7 lb liquid line or above it.
- Tipped: gross weight under half the tare.

`metricsService` skips a type that is already open on that node.

## `sapFlow.js`

`sapRunFromTemps({ tempMinF, tempMaxF, precipIn })`.

Sap runs when the night is below 32°F and the day climbs back above freezing. A larger swing produces more flow, up to about 2.6 gallons per tree. Rain on a thaw adds a little flow and lowers sugar. A day that peaks at 55°F or more cuts the run. A day that never really thaws (`tempMax <= 34` and `tempMin <= 28`) is marked ice and the liquid flow is reduced.

Sugar on a run starts near 2.55% and falls as the afternoon warms or rain dilutes it.

`describeSapChange` compares today’s flow index with the previous live snapshot. An increase of 0.12, or the first freeze-thaw after a quiet day, is what raises the Sap Run alert.

## `sites.js`

Campus coordinates used for OpenWeather and for the small temperature offset in the historic model:

| Site | Latitude | Longitude | Offset °F |
| --- | --- | --- | --- |
| Alumni House | 43.084 | -77.6738 | +0.4 |
| Chabad House | 43.0849 | -77.6802 | 0 |
| Red Barn | 43.0897 | -77.6688 | -0.8 |

Live weather is still one campus reading. The offsets only nudge the modeled historic flow.

## `availability.js`

Sugarbush clock is `America/New_York`.

`suggestCollectionWindows` offers 8:00–10:00, 10:00–12:00, 12:00–14:00, 14:00–16:00, and 16:00–18:00 over the next seven days, skipping blocks that overlap Google busy time or that start within 30 minutes.

`validateChosenWindow` is the rule for a time the student typed themselves. Suggestions are not required. The window must be 30 minutes to 6 hours, not in the past, not more than three weeks out, and not overlapping a busy range.

## Hardware placement (operational, not a function)

One hub, indoors, near a window and a power outlet. One tracked node at each of the three sites above. PostgreSQL is the system of record. See the [hardware guide](../../docs/hardware.md) for Pi forwarding and retries. Export from Sugar Woods is the path out to another archive.
