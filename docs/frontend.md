# Frontend

[Docs index](README.md) · [Local setup](setup-development.md) · [Frontend package](../Maple-Sugar-FE/README.md)

The React 19 app uses Vite, React Router, Material UI, and Leaflet. [Pages](../Maple-Sugar-FE/src/pages) use [services and hooks](../Maple-Sugar-FE/src/services), which call [repositories](../Maple-Sugar-FE/src/data/repositories) through [the API client](../Maple-Sugar-FE/src/data/apiClient.js). Form validation, calculations, and client capability checks live in [business rules](../Maple-Sugar-FE/src/business). The API enforces permissions and validates persisted data.

## Data modes

| `VITE_API_MODE` | Behavior |
| --- | --- |
| `http` | Makes credentialed requests to `VITE_API_BASE_URL` (default `/api`) and uses Google sign-in. This is the tracked development setting and normal Compose build mode. |
| `mock` | Uses in-memory fixtures and exposes role buttons on `/login`. Local mock edits reset when the app reloads. |
| `hybrid` | Uses the API for sign-in, roles, users, profile, notifications, and schedule. Other repository calls use the mock transport. |

Vite inlines these values at build time. Restart Vite or rebuild the web image after changing them. The server's separate [Live / Test setting](backend.md#live-and-test-data) applies to API-backed data. See [demo setup](../DEMO.md) and the [transport diagram](architecture.md#frontend-transports-and-test-data).

## Pages

| Route | Purpose |
| --- | --- |
| `/`, `/login`, `/privacy` | Public landing page, sign-in, and privacy policy. `/auth/callback` completes sign-in. |
| `/dashboard` | The Bush shows weather, latest bucket fill, and tree status. Shelf life follows the bucket batch across tree swaps. |
| `/map` | Fleet map with tree and gateway locations. |
| `/nodes/:nodeId` | Tree detail, readings, and role-gated field actions. |
| `/deploy` | Manage gateways and nodes, calibrate or flash a board. See [deployment and flashing](deploy-and-flasher.md). |
| `/table` | Sugar Woods, historical readings, comparisons, and exports. |
| `/collection` | Enter and review collection rounds by stand and tree. Drafts and the offline submission queue use browser storage. |
| `/notifications` | Open and resolved alerts, with links to create schedule tasks. |
| `/schedule` | View or claim shifts, with management tools for Admin. See the [schedule guide](schedule.md). |
| `/admin` | Users, sensor lifecycle and recovery, data mode, and audit controls. |
| `/profile`, `/tutorials` | Profile, preferences and account actions, plus role-specific tutorials. |
| `/feedback` | Feedback in a mock build. Hosted handling depends on the deployment. |

See [route declarations](../Maple-Sugar-FE/src/routes/AppRoutes.jsx) for legacy redirects and [navigation capabilities](../Maple-Sugar-FE/src/routes/navigation.js) for access. After sign-in, a remembered route opens if the role can visit it. Otherwise users land on The Bush.

## Collection flow

```mermaid
flowchart LR
  Start["Select stand and trees"] --> Draft["Enter weights and save draft"]
  Draft --> Review["Review sap, ice and notes"]
  Review --> Submit{"Network available?"}
  Submit -->|Yes| API["Submit collection round"]
  Submit -->|No| Queue["Store in offline queue"]
  Queue -->|Retry when online| API
  API --> History["Recent collections"]
```

Each tree submission has its own idempotency reference. The API records the weight reading, collection log and journal entry and updates its alerts in one transaction. See [collections in the API reference](../Maple-Sugar-BE/docs/api.md#collection).

## Build and test

Use `npm run lint`, `npm test` and `npm run build` in `Maple-Sugar-FE`. [Frontend CI](../.github/workflows/frontend-ci.yml) runs all three. The [Dockerfile](../Maple-Sugar-FE/Dockerfile) builds with Node 22 and serves the SPA with nginx. The [nginx template](../Maple-Sugar-FE/nginx.conf.template) supplies SPA fallback, firmware caching rules, and the API proxy.

[Live weight helpers](../Maple-Sugar-FE/src/business/liveWeight.js) still define 2026 and node IDs 1 and 2 as defaults. Check Dashboard and Sugar Woods when extending charts to another year or node set.
