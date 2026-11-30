# Frontend (`Maple-Sugar-FE`)

## Pages and routes

### Public

| Route | Page | Notes |
| --- | --- | --- |
| `/` | `LandingPage` | Project overview, what each role does, Google sign-in button, demo role buttons in mock mode, and a button to start the guided tour. A signed-in visitor is redirected to the page they were headed to (if their role may visit it, via `canVisit`) or to their landing route. |
| `/login` | `LoginPage` | The landing page plus a privacy policy link. Shows the `?error=` banner from a failed OAuth. |
| `/auth/callback` | `AuthCallbackPage` | Landing after the Google redirect; sends the user to their landing route, or back to `/login?error=...` if the session did not start. |
| `/privacy` | `PrivacyPage` | Privacy policy. Google's OAuth consent screen links here, so it must work signed out. Keep it in step with what the API stores and sends. |
| `*` | `NotFoundPage` | "Page not found" with a link back to the role's landing route. |

### Signed in

Every route below sits inside `ProtectedRoute` + `AppShell`. The capability gate comes from `ROUTE_CAPABILITIES` in `routes/navigation.js`, which both the router and the post-login redirect read. A signed-out visitor is sent to `/login` and returned afterwards; a role without the capability sees a "You do not have access to this page" screen. Each route sets a unique `document.title` (`<Title> - Maple Sugaring`).

| Route | Page (title) | Capability | Notes |
| --- | --- | --- | --- |
| `/dashboard` | `DashboardPage` ("The Bush") | `view_dashboard` | Live weather and week forecast, bucket fill and battery per tree, status chips, a fleet map card, and KPI cards (weight readings, sap in the buckets now, sugar content, shelf life, estimated syrup). Shelf life is timed per bucket batch (the sap in one bucket since it was last emptied), so a bucket keeps its clock when moved between trees and a tree with an empty bucket shows none. A node that stopped reporting shows its last weight as stale, not current. |
| `/map` | `FleetMapPage` ("Fleet map") | `view_dashboard` or `view_nodes` | Leaflet map of node locations with a status legend (online, degraded, stale, offline, maintenance; each with its own shape as well as color), site and status filters, name search, and a list view on narrow screens. `?site=` and `?node=` deep-link a stand or a node. |
| `/nodes/:nodeId` | `NodePage` ("Sensor Node") | `view_dashboard` | One tree: battery, bucket, signal and health, weight chart with a timescale picker, location map, calibration card, and field actions (record collected, park for maintenance, mark online, flag a problem, assign a shift). |
| `/deploy` | `DeployPage` ("Deploy") | `deploy_nodes` | Register and edit gateways; add, edit, delete and flash nodes (tree name, stand, gateway, location, packet interval, empty bucket weight); clear and reflash boards. See [deploy-and-flasher.md](deploy-and-flasher.md). |
| `/table` | `SapDataPage` ("Sugar Woods") | `view_data_table` | Weight chart per tree and in total, date range and view filters, CSV and PDF export (`business/weightExport.js`; both built from the same rows, jsPDF loaded on demand). Roles with `edit_data` get `ReadingCorrections` to correct a reading with a reason (audited, revision-checked). |
| `/collection` | `CollectionPage` ("Collection") | `record_data` | Collection rounds: a tree checklist, the next tree offered after each save, and a round summary. Each entry takes weight (prefilled from a fresh sensor reading), Brix, ice, and notes, with a syrup estimate. Ice reweigh: with "Ice in the bucket" on, the student removes the ice and power-cycles the node; the form waits up to a minute for the new reading and fills in the weight, or saves flagged as not reweighed (`business/iceReweigh.js`). Recent collections list below. See [Collection storage](#collection-storage-on-the-phone). |
| `/notifications` | `AlertsPage` ("Notifications") | `view_alerts` | Open and resolved alerts grouped by type, escalation timing, resolve and reopen, link from an alert to a schedule task, and a prompt to allow browser notifications. Reached from the top bar bell, not the nav list. |
| `/schedule` | `SchedulePage` ("Schedule") | `view_schedule` | Claim and complete shifts, filter by stand and task, view past shifts. Admins (`manage_schedule`) also get `ShiftAdminPanel` to post open shifts or assign a student. See [schedule.md](schedule.md). |
| `/admin` | `AdminPage` ("Admin") | `manage_users` | Invite users, change roles, lock accounts, set or clear access end dates, remove users, sensor lifecycle (`SensorLifecycleCard`), site data mode (live vs. test) and audit history (`Issue49Admin`, `http` mode only). |
| `/profile` | `ProfilePage` ("Your profile") | none (every signed-in role) | Name and pronouns, email preferences (`EmailPreferencesCard`: critical alerts and shift emails; admins can send a test email). |
| `/tutorials` | `TutorialsPage` ("Tutorials") | `view_guides` | Step-by-step tutorials on clickable practice screens, filtered to the viewer's role. |
| `/feedback` | `FeedbackPage` ("Provide feedback") | none | **Mock mode only** (the route and nav item do not exist in `http`/`hybrid`). Posts an Idea/Bug/Other message to `/api/feedback`, the Vercel function in `Maple-Sugar-FE/api/feedback.js`, which forwards it to `DISCORD_WEBHOOK_URL`. |

### Navigation and roles

The sidebar (1200px and wider) lists nav items in this order: The Bush, Map, Deploy, Schedule, Collection, Sugar Woods, Admin (plus Provide feedback in mock mode). Narrower screens get a bottom bar with up to four items (in the order Home, Map, Collect, Schedule, Data, Deploy, filtered by role) and an **All pages** sheet. Notifications, Profile and Tutorials are linked from the top bar and the account menu, not the nav list. A role's landing route is its first visible nav item (The Bush for every current role).

| Page | Admin | Student | MSS Member |
| --- | :-: | :-: | :-: |
| The Bush, Map, Sensor Node | Yes | Yes | Yes |
| Deploy | Yes | | Yes |
| Schedule | Yes (manage) | Yes (claim) | |
| Collection | Yes | Yes | |
| Sugar Woods (view, export) | Yes (+ corrections) | Yes | Yes |
| Notifications | Yes | Yes | |
| Admin | Yes | | |
| Profile, Tutorials | Yes | Yes | Yes |


## Source layout (`Maple-Sugar-FE/src`)

| Folder | Role |
| --- | --- |
| `pages/` | One component per screen. Signed-in pages are lazy-loaded in `routes/AppRoutes.jsx`; the public pages (landing, login, callback, privacy, not found) load eagerly. |
| `routes/` | `AppRoutes.jsx` (route table, page titles, legacy redirects), `ProtectedRoute.jsx` (auth + capability guard, "no access" screen), `navigation.js` (nav items, mobile nav order, landing route, `ROUTE_CAPABILITIES`, `canVisit`). |
| `components/layout/` | `AppShell`, `TopBar` (tour button, alert bell, browser notification on new alerts), `MainNav` (sidebar), `AppNavigation` (mobile bottom bar and **All pages** sheet, links to Notifications, Profile, Tutorials, sign out), `FieldOverview`, `Footer`. |
| `components/charts/` | `ChartCard`, `KpiCard`, `SeriesChart` (`WeightChart`, `SiteForecastFigure`), `AccessibilityChartWrapper`, `chartColors.js`. |
| `components/map/` | Leaflet fleet map (`FleetMap`, `FleetMapCard`, `FleetMapLegend`, `FleetNodeList`, `NodePopupContent`, `statusMarker.js`) and location widgets (`LocationPicker`, `LocationPickerMap`, `LocationViewMap`, `LocationWidget`). |
| `components/collection/` | `TreeChecklist`, `RoundSummary`, `SyrupEstimate`, `CollectionHistory`. |
| `components/deploy/` | `GatewayCard`, `NodeRow`, `CalibrationCard` (LoRa tare and test-weight wizard), `SensorLifecycleCard`, `useNow.js`. |
| `components/common/` | `PageHeader`, `StateBlock` (`AsyncBlock`, `EmptyBlock`, `ErrorBlock`, `SkeletonRows`), `MeterBar`, `NodeStatusChip`, `ConfirmDialog`, `ColumnCards`, `format.js`, `meterColors.js`, `statusGlyph.js`. |
| `components/tour/` | Guided tour (`TourProvider`, `TourOverlay`, `tourSteps.js`). Tour state lives in `sessionStorage` so it survives the Google sign-in round trip. |
| `components/tutorials/` | `tutorialSteps.js` (per-role tutorial content) and `PracticeScreens.jsx` (clickable mock screens). |
| `components/` (other) | `schedule/ShiftAdminPanel.jsx`, `schedule/TimePickerDialog.jsx`, `notifications/EmailPreferencesCard.jsx`, `ReadingCorrections.jsx` (audited reading edits), `Issue49Admin.jsx` (site data mode + audit history), `CollectionLogHistory.jsx`, `gauge.jsx`. |
| `services/` | Page-facing wrappers (`adminService`, `alertService`, `authService`, `collectionService`, `dashboardService`, `guideService`, `journalService`, `metricsService`, `nodeService`, `notificationService`, `profileService`, `scheduleService`, `settingsService`, `weatherService`) and hooks in `services/hooks/` (`useAsync`, `useAction`, `useNodes`, `useGateways`, `useFleetMap`, `useReadings`, `useSchedule`, `useProfile`, ...). |
| `data/` | `apiClient.js`, `ApiError.js`, `transports/` (`httpTransport`, `mockTransport`, `hybridTransport`), `repositories/` (one per API area), `cache/` (`queryCache.js`, an in-memory TTL cache that mirrors the backend Redis pattern, and `cacheKeys.js`), `fixtures/seed.js`, `offlineQueue.js`, `draftStore.js`, `roundStore.js`, `clientRef.js`. |
| `business/` | Client-side rules: `permissions`, `validation`, `aggregation`, `sugarContent`, `spoilage`, `shelfLife`, `yieldMetrics`, `liveWeight`, `alertSchedule`, `bucketAlerts`, `calibration`, `iceReweigh`, `collectionRound`, `collectionLogGroups`, `nodeMapStatus`, `sensorLifecycle`, `weekWindows`, `weightExport`. |
| `context/` | `AuthProvider.jsx` and `auth.js` (session, `can()`). |
| `hardware/` | `heltecFlash.js`, the Web Serial flasher. |
| `theme/` | RIT colors, design tokens, MUI theme, light/dark `ColorModeProvider`. |

Repositories never call `fetch` directly; they go through `apiClient`, which picks the transport from `VITE_API_MODE`. The one exception is the mock-only Feedback page, which posts straight to `/api/feedback`.

## Data modes

| `VITE_API_MODE` | Transport | Use |
| --- | --- | --- |
| `http` | `httpTransport.js`: `fetch` to `VITE_API_BASE_URL` (default `/api`), `credentials: 'include'`, 8 second timeout, optional `Authorization: Bearer`. A 401 triggers one shared (single-flight) `POST /auth/refresh` before retrying. | Real API. |
| `hybrid` | `hybridTransport.js`: auth, profile, notifications, schedule, users and roles go to the real API; everything else (sensor data, collections, deploy) stays on the mock. The real session is mirrored into the mock so mock records carry the real author. | Demos that need real Google sign-in, Calendar events and emails without live sensors. |
| `mock` (default when unset) | `mockTransport.js`: in-memory copy of `fixtures/seed.js` with simulated latency. | UI work, demos. The landing page shows one demo sign-in button per role, and the Feedback page is enabled. |