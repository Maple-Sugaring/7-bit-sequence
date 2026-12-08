# Deployment and operations

[Docs index](README.md) · [Configuration](configuration.md) · [Troubleshooting](troubleshooting.md)

## Choose the stack

| Environment | Procedure |
| --- | --- |
| Local development | Use the [base Compose stack](setup-development.md#option-3-docker-compose) at `http://localhost:8080`. |
| RIT field deployment | Use the [RLES runner workflow](deploy-rles.md) with [host configuration and the Compose overlay](../deploy/rit/README.md). RIT terminates public TLS upstream of nginx. |
| Sponsor demo | Use [mock or hybrid setup](../DEMO.md). The [Vercel workflow](../.github/workflows/deploy-vercel-mock.yml) builds the standalone mock frontend. |
| Historical EC2 stack | See the [retired Terraform deployment](../terraform/README.md) for its manual workflow and backup procedures. |

## Health and logs

- Request `/api/health` through nginx. Express serves `/health` and reports `status`, `database`, `cache`, and `uptimeSeconds`. PostgreSQL failure returns 503. A Redis outage degrades caching and can still return 200.
- Run `docker compose ps` and `docker compose logs -f api`. On RLES, include the [overlay and env-file flags](deploy-rles.md#deploy) with each command.
- For RLES, compare `/deployment.json` with the intended Git SHA. Use an image rebuild for any `VITE_*` change.
- PostgreSQL data lives in the `postgres_data` volume. `docker compose down` preserves this volume. Adding `-v` deletes it.

## Operating the hardware

1. Register a gateway on Deploy with the same code as `GATEWAY_CODE` on the Pi.
2. Add each tree and [flash its board](deploy-and-flasher.md). Tare with the platform empty. Follow the [load cell calibration flow](hardware.md#calibration-from-the-app) when using a known test weight.
3. Confirm the Pi sees node packets, then configure [API forwarding](../gateway/raspberry-pi/README.md#run). Check the app for readings and inspect the Pi status page when a device stops reporting.
4. Use Admin for sensor lifecycle and recovery. The Deploy page controls node reporting intervals, which are returned to the Pi on ingest and relayed to the node.

The [check-ingest script](../Maple-Sugar-BE/scripts/check-ingest.js) writes a sample reading. Use it against a development target with a configured test node.

## CI

| Workflow | What runs |
| --- | --- |
| [Frontend CI](../.github/workflows/frontend-ci.yml) | ESLint, Vitest, Vite build. Runs on every PR plus matching pushes. |
| [Backend CI](../.github/workflows/backend-ci.yml) | Environment sync, ESLint, Node tests on backend changes. |
| [Deploy to RLES](../.github/workflows/deploy-rles.yml) | Manual dispatch from `main`. Checks the commit on hosted runners, deploys from the RLES runner. |
| [Deploy mock to Vercel](../.github/workflows/deploy-vercel-mock.yml) | Publishes a mock build on qualifying pushes to `main`. |
| [Discord main-push notification](../.github/workflows/discord-main-push.yml) | Runs the Python notifier when `main` changes. |

Run native firmware tests and Pi tests using the [hardware guide](hardware.md) and [gateway README](../gateway/raspberry-pi/README.md).

## Discord notification on push to main

Configure `DISCORD_WEBHOOK_URL` in repository Actions secrets using the [Discord workflow guide](../.github/discord-notifications.md). The workflow links to the pushed commit and disables mentions. Check the Actions log if the webhook fails.
