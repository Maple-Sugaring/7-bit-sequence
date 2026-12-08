# Maple Sugaring

The RIT Maple Sugaring monitoring system (7-Bit Sequence, ISTE 501) tracks sap bucket weight and sensor health, records collections, and coordinates volunteer shifts.

```mermaid
flowchart LR
  Node["Heltec node and load cell"] -->|LoRa| Gateway["Heltec gateway"]
  Gateway -->|USB serial| Pi["Raspberry Pi"]
  Pi -->|HTTPS| API["Express API"]
  API --> DB[("PostgreSQL")]
  Web["React web app"] <-->|JSON over HTTPS| API
```

| Folder | What it is |
| --- | --- |
| `Maple-Sugar-FE/` | React + Vite web app (Material UI, RIT theme) |
| `Maple-Sugar-BE/` | Express API with Postgres, Redis and Google sign-in |
| `firmware/` | PlatformIO firmware for the Heltec WiFi LoRa 32 V3 nodes and gateway |
| `gateway/raspberry-pi/` | Pi app that reads the gateway over USB and POSTs to `/api/ingest` |
| `terraform/` | EC2 production deployment (Caddy, Compose, S3 backups) |
| `docs/` | Architecture, setup, operations, configuration, troubleshooting, handoff |

## What the app does

Sign-in is Google OAuth, limited to invited accounts on `g.rit.edu` and `rit.edu` by default. Pages are gated by role:

| Role | Access |
| --- | --- |
| Admin | Everything: users, schedule management, data edits |
| Student | Dashboard, recording, readings table, alerts, claiming shifts |
| MSS | Dashboard and readings table (with CSV export) for outreach review |

Main routes: `/dashboard`, `/map`, `/deploy`, `/schedule`, `/collection`, `/table`, `/notifications`, `/profile`, `/tutorials`, plus Admin-only `/admin` (admins also get shift management on `/schedule`). The full list is in [docs/frontend.md](docs/frontend.md).

## Quick start

- **Explore the UI.** Use Node 22.13+ on the Node 22 line, or Node 24+. In `Maple-Sugar-FE`, run `npm ci`. Copy [the frontend env example](Maple-Sugar-FE/.env.example) to `.env.local`, set `VITE_API_MODE=mock`, then run `npm run dev`. Open `http://localhost:5173` and choose a demo role under **Sign in**.
- **Run the full stack.** Follow the [local Docker Compose setup](docs/setup-development.md#option-3-docker-compose) for PostgreSQL, Redis, the API and the web app at `http://localhost:8080`. Real sign-in requires a Google OAuth client and a provisioned account.
- **Work on the API and UI together.** Follow the [local process setup](docs/setup-development.md#option-2-ui--api-local-processes) to run Vite and Express with a local PostgreSQL database.

## Find your way around

| Area | Start here |
| --- | --- |
| System design, telemetry, sessions, and data modes | [Architecture](docs/architecture.md) |
| UI routes, roles, and demos | [Frontend](docs/frontend.md) · [Roles and logins](docs/roles-and-logins.md) · [Demo modes](DEMO.md) |
| API, schema, and tests | [Backend](docs/backend.md) · [HTTP API](Maple-Sugar-BE/docs/api.md) |
| Firmware, flashing, and installation | [Hardware](docs/hardware.md) · [Browser flasher](docs/deploy-and-flasher.md) · [Pi gateway](gateway/raspberry-pi/README.md) · [Load cell platforms](hardware/platforms/README.md) |
| Deploy or operate the system | [RLES deployment](docs/deploy-rles.md) · [Operations](docs/operations.md) · [Configuration](docs/configuration.md) |
| Maintain or hand over the project | [Documentation index](docs/README.md) · [Troubleshooting](docs/troubleshooting.md) · [Handoff](docs/HANDOFF.md) |

The field stack uses the [RIT RLES Compose overlay](deploy/rit/README.md). The repository retains the [retired EC2 deployment](terraform/README.md) for reference and manual recovery. Local Compose and RLES use the real API. The separate [Vercel demo workflow](.github/workflows/deploy-vercel-mock.yml) builds the mock UI.

## Verify changes

Run `npm run lint` and `npm test` in each npm package, then `npm run build` in `Maple-Sugar-FE` and `npm run check-env` in `Maple-Sugar-BE`. See [setup and development](docs/setup-development.md#commands) for more commands and [backend testing](Maple-Sugar-BE/docs/testing.md) for PostgreSQL integration tests.
