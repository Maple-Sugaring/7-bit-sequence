# Configuration reference

[Local setup](setup-development.md) · [RLES host setup](../deploy/rit/README.md) · [Troubleshooting](troubleshooting.md)

## API

For local use, copy [the backend example](../Maple-Sugar-BE/.env.example) to `Maple-Sugar-BE/.env`. Existing process variables take precedence. RLES reads its host-owned `backend.env` through [the overlay](../deploy/rit/compose.rit.yml). Keep credentials in the deployment's environment files. `npm run check-env` checks the example against [the configuration loader](../Maple-Sugar-BE/src/config.js).

| Variables | Defaults and use |
| --- | --- |
| `DATABASE_URL`, `REDIS_URL` | PostgreSQL is required. Redis is optional and enables caching. Compose supplies both container addresses. |
| `NODE_ENV`, `PORT`, `TRUST_PROXY_HOPS`, `LOG_LEVEL` | Port `3000` and one trusted proxy hop by default. Log level defaults to `info` in production or `debug` otherwise. |
| `JWT_SECRET` | Set a secret of at least 32 characters in production. Development has a throwaway fallback. The key signs access JWTs and derives the Calendar encryption key. Rotating it invalidates existing access JWTs and requires Calendar reconnection. |
| `ACCESS_TOKEN_TTL_MINUTES`, `REFRESH_TOKEN_TTL_DAYS` | `15` minutes for `maple_session` and `30` days for the rotating `maple_refresh` cookie. The OAuth state cookie is `maple_oauth_state`. |
| `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | Required Google OAuth web client credentials. |
| `PUBLIC_API_URL`, `PUBLIC_WEB_URL` | Browser-facing URLs. Code defaults to `http://localhost:5173/api` and `http://localhost:5173`. Local Compose uses port `8080`. Register `{PUBLIC_API_URL}/auth/google/callback` with the Google client. |
| `ALLOWED_EMAIL_DOMAINS`, `CORS_ORIGINS` | Comma-separated domain allowlist and additional browser origins. The example allows `g.rit.edu` and `rit.edu`. An empty allowlist accepts any domain with an invited account. The public web origin is always allowed. |
| `BOOTSTRAP_ADMIN_EMAILS` | Comma-separated emails promoted to Admin on boot. Base Compose provides a list. RLES takes its list from the host's backend env file. |
| `OPENWEATHER_API_KEY`, `SUGARBUSH_LATITUDE`, `SUGARBUSH_LONGITUDE` | Optional live weather. Location defaults to `43.084`, `-77.680`. |
| `GATEWAY_INGEST_TOKEN` | Shared credential for [sensor ingest](../Maple-Sugar-BE/docs/api.md#sensor-ingest). Match the Pi's value. A blank token disables ingest. |
| `GMAIL_REFRESH_TOKEN`, `BREVO_API_KEY`, `MAIL_FROM`, `MAIL_FROM_NAME` | Configure Gmail API delivery or Brevo. Gmail takes precedence when configured. See [mail services](../Maple-Sugar-BE/docs/services.md#email-mailservice-notificationservice-shiftnotifications). |
| `SMTP_URL`, `ALERT_FROM`, `ALERT_EMAILS` | SMTP fallback for critical alerts and additional alert recipients. |
| `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `TWILIO_FROM`, `ALERT_SMS_TO` | Optional critical-alert SMS. |
| `ALERT_ESCALATION_MINUTES`, `SHIFT_REMINDER_HOURS` | Defaults to `30` minutes and `12` hours. Set escalation to `0` to disable it. |
| `METRICS_RAW_RETENTION_DAYS` | Defaults to `400`. Set `0` to disable or use at least `30` days. See [retention](../Maple-Sugar-BE/docs/ddl.md#retention-and-aggregation-bru-007-migration-018). |

## Frontend

Copy [the frontend example](../Maple-Sugar-FE/.env.example) to `Maple-Sugar-FE/.env.local` for Vite overrides.

| Variable | Use |
| --- | --- |
| `VITE_API_BASE_URL` | Public API prefix, default `/api`. |
| `VITE_API_MODE` | Build-time transport, `http`, `mock`, or `hybrid`. The checked-in settings select `http`. See [data modes](frontend.md#data-modes). |
| `API_UPSTREAM` | nginx runtime setting, default `http://api:3000`. |
| `RLES_DEPLOY_SHA` | Web image build arg set by the RLES overlay for `/deployment.json`. |

## Raspberry Pi gateway

Copy [the Pi example](../gateway/raspberry-pi/config.example.env) to `gateway/raspberry-pi/.env` and follow [Pi setup](../gateway/raspberry-pi/README.md). Set serial port and baud via `GATEWAY_SERIAL` and `GATEWAY_BAUD`. `DASHBOARD_HOST` and `DASHBOARD_PORT` control the diagnostics page. Enable `FORWARD_TO_SERVER` after verifying local packets and setting `GATEWAY_CODE`, `MAPLE_API_URL` and `GATEWAY_INGEST_TOKEN`.

## Workflow configuration

See [operations](operations.md#ci) for workflow entry points and [Discord setup](../.github/discord-notifications.md) for the `DISCORD_WEBHOOK_URL` repository secret.
