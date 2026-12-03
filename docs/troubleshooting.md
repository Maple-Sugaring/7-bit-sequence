# Troubleshooting

[Docs index](README.md) · [Configuration](configuration.md) · [Operations](operations.md)

## Web app and API

| Symptom | Likely cause and fix |
| --- | --- |
| API exits at boot with "Invalid configuration" | A required variable is missing: `DATABASE_URL`, `JWT_SECRET` in production (32+ chars), `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`. The message lists each. |
| `docker compose up` fails: env file required | Create `Maple-Sugar-BE/.env` from `.env.example`. For RLES, use the [overlay and host env files](deploy-rles.md#deploy). Express requires Google client settings in both stacks. |
| `/api/api/...` 404s | Express routes are mounted at the root. nginx and the Vite proxy strip `/api`; do not add an `/api` prefix inside Express. |
| UI loads but every call returns 502 | The `api` container is down or `API_UPSTREAM` is wrong. nginx resolves it per request. Check `docker compose ps` and `logs api`. |
| Google error `redirect_uri_mismatch` | `PUBLIC_API_URL` must match the registered redirect URI byte for byte, no trailing slash. Register `{PUBLIC_API_URL}/auth/google/callback`. |
| Sign in returns `NOT_PROVISIONED` | The email has no invite. Add it on the Admin page or in `BOOTSTRAP_ADMIN_EMAILS`. |
| `ACCOUNT_EXPIRED` | User inactive or past `Account_Expiry`. Admin can extend or unlock. |
| Sign in works but session is lost | Cookie origin mismatch: open the app at the host in `PUBLIC_WEB_URL`, send credentials, and set `CORS_ORIGINS` for any extra origin. |
| `/health` returns 503 | Postgres unreachable. Redis problems alone do not cause 503. |
| Slow or stale data, cache warnings in logs | Redis down; the API falls back to SQL. Safe to ignore or fix `REDIS_URL`. |
| Calendar features say connect Calendar (409 `CALENDAR_REQUIRED`) | The user has no stored refresh token. Sign in again to grant Calendar, or use `/auth/google/calendar`. |
| After rotating `JWT_SECRET`, Calendar sync fails | Refresh tokens were encrypted with a key derived from the old secret. Users must reconnect Calendar. |
| Live weather panel empty | `OPENWEATHER_API_KEY` is unset (`Configured: false`) or the call failed (502 `WEATHER_FAILED`). |
| White screen in Vite dev | MUI CJS helpers not pre-bundled; `optimizeDeps.include` in `vite.config.js` exists for this. Clear `node_modules/.vite`. |
| Mock login buttons missing | `VITE_API_MODE` is not `mock` (the tracked `Maple-Sugar-FE/.env` sets `http`). Use `.env.local`. Restart Vite. |
| Mock login buttons visible in a deployed build | The image was built with `VITE_API_MODE=mock`. Rebuild with `http`. |
| My changes to a Vite env var do nothing in Docker | VITE values are baked at build time. `docker compose build web`. |
| A fixture node or shift keeps disappearing | Startup clears legacy seed rows. Use the site-wide [Test mode](backend.md#live-and-test-data) to see the current demo fixtures. |
| CI fails "env sync" | You added or removed an env var read in `config.js` without updating `.env.example` (or vice versa). |

## Hardware: flashing from the Deploy page

| Symptom | Fix |
| --- | --- |
| "USB flashing needs Chrome or Edge" | Web Serial is unavailable. Use Chrome or Edge on desktop. |
| "Chrome could not open the bootloader" | Hold PRG, tap RST, release PRG, then press Flash (or Clear flash) once. Try another USB cable (data, not charge-only). |
| "This site is not serving the Heltec firmware yet" or "firmware ... is empty" | `/firmware/manifest.json` or a part is missing or tiny. Check `Maple-Sugar-FE/public/firmware/` and the nginx `/firmware/` location. |
| Board boots but OLED says "No node code" | Identity block at `0x670000` missing. Flash again from Deploy. |
| Board never starts after a manual flash | The field image is built DIO; a QIO write bricks boot on the V3. The web flasher uses `dio`. |
| Chrome crashes on repeated resets (macOS) | The flasher connects once by design. Do not retry rapidly; unplug and replug. |
| OLED is blank on a deployed node | Normal: between reports the node sleeps with the panel off. Press PRG for 2 minutes of live weight. |
| Serial console does not answer | The node is asleep. Press PRG, or reopen the port (that resets the board into service mode), then type `STATUS`. |
| `load-cell` alert, OLED "HX711 not found" | Nothing answered on GPIO 6/7: check the HX711's 3V3 and GND, then DT (white) and SCK (green). Swapping DT and SCK is detected and corrected (`STATUS` shows `wiring=DT/SCK swapped`), so swapping them does not fix this one. |
| `load-cell` alert, OLED "HX711 data stuck" | DT stays low or high for the whole burst: the HX711 has lost power, or DT is shorted. |
| `load-cell` alert, OLED "Load cell open" or "Load cell noisy" | The amplifier answers but the bridge does not: check E+ E- A+ A- at the HX711 and the cell wires in the platform tray. |
| `unstable` alert | The trimmed spread stayed over 0.5 lb on three bursts in a row (about 7 s): wind on the bucket, a loose cable, or a platform touching something. |
| `reversed` alert | More than 1 lb below the tare: re-tare with the platform empty, or the cell is mounted upside down. |
| `untared` / OLED "Not tared" | Hold PRG 3 s with an empty platform, or Tare from the tree page. |
| Battery shows "—" | No pack on the SH1.25-2P port, or the gateway still runs the old image (it reported 100% for a missing value, so flash it to see "—"). |
| Battery % looks off | Measure the pack with a multimeter and send `BATCAL <mV>` (for example `BATCAL 3987`) in service mode. Charging over USB reads the charge voltage, close to 100%. |
| Node reports every 30+ minutes, OLED "Battery low" | The pack is under 3.3 V. The node reports, then deep-sleeps 30 minutes (or the interval, if longer) until the solar panel brings it back above 3.4 V. Under 3.15 V it does not transmit at all. |

## Hardware: radio and Pi

| Symptom | Fix |
| --- | --- |
| Pi page stays "Waiting for packets" | Antennas on all boards; nodes powered and past their first TX (node 002 waits 10 s on the `node_002` build); same radio settings (915.125 MHz, SF9, BW125, CR 4/5, sync 0x12); gateway OLED should leave "Waiting for nodes". |
| Pi cannot open the serial port | `ls -l /dev/ttyACM0`; set `GATEWAY_SERIAL` to the right tty; `sudo usermod -aG dialout "$USER"` and log in again. |
| Pi shows readings but server shows nothing | `FORWARD_TO_SERVER=1`? Token set? Read the forward status on the Pi page: 401 bad token, 422 rejected (read the detail), 503 server has no `GATEWAY_INGEST_TOKEN`. |
| 422 on ingest | Unknown `Node_Code`, node registered to a different gateway than `GATEWAY_CODE`, or weight failed bucket rules (above the 5 gal liquid or 6 gal ice limit plus gross-weight slack). Register the node on Deploy under the right gateway. |
| Same reading counted twice | It is not: the same node and `Recorded_At` returns `Duplicate: true`. |
| Node ignores interval change | Interval is delivered as a downlink right after a node transmits; the Pi only sends it after an accepted reading whose `Desired_Interval_Seconds` differs. Wait one packet. Valid range 60 to 86400 s. |
| Node Offline / Missed Readings alerts | No reading for 45 minutes (offline) or two intervals (late). Check power, antenna, Pi, network. Nodes set to Maintenance are skipped. |
| `pio` upload fails on a Mac | `platformio.ini` pins `/dev/cu.usbserial-0001`. Edit `upload_port` and `monitor_port`. |
