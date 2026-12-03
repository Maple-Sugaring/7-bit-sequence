# Architecture

[Docs index](README.md) · [Frontend](frontend.md) · [Backend](backend.md) · [Hardware](hardware.md)

## System overview

Load cells and Heltec nodes measure gross bucket weight. A Heltec gateway receives LoRa packets and writes JSON lines over USB serial. The Raspberry Pi handles HTTP forwarding and hosts a separate diagnostics dashboard. This lets the field nodes transmit over radio while the Pi connects to the server over IP.

```mermaid
flowchart LR
  Node["Load cell, HX711, Heltec node"] -->|LoRa| Gateway["Heltec gateway"]
  Gateway -->|USB serial JSON| Pi["Pi receiver and status page"]
  Pi -->|POST /api/ingest| Web["nginx"]
  Browser["Browser"] <-->|UI and /api| Web
  Web -->|Express paths| API["Express API"]
  API --> Postgres[("PostgreSQL")]
  API -.-> Redis[("Optional Redis cache")]
  API --> Google["Google OAuth and Calendar"]
  API -.-> Weather["OpenWeather"]
  API -.-> Mail["Email and SMS providers"]
```

[Hardware wiring and packet formats](hardware.md) · [Pi setup](../gateway/raspberry-pi/README.md) · [RLES deployment](deploy-rles.md)

## Request path

```mermaid
sequenceDiagram
  participant Browser
  participant Proxy as nginx or Vite
  participant API as Express
  participant DB as PostgreSQL
  Browser->>Proxy: GET /api/metrics with session cookie
  Proxy->>API: GET /metrics
  API->>API: Check user, capability, and data mode
  API->>DB: Query readings on cache miss
  DB-->>API: Rows
  API-->>Proxy: JSON
  Proxy-->>Browser: JSON
```

The [nginx template](../Maple-Sugar-FE/nginx.conf.template) and [Vite proxy](../Maple-Sugar-FE/vite.config.js) strip the public `/api` prefix. Express validates input and authorizes requests. Routes call services for multi-step work and can call repositories directly for simple queries. Repositories own SQL and map results to the [JSON contract](../Maple-Sugar-BE/docs/dal.md#mappers).

Google OAuth signs in provisioned users. The API issues a short-lived access JWT and an opaque refresh token. The browser can renew the session through `POST /api/auth/refresh`. The API stores only hashes of session refresh tokens. Calendar uses a separate, encrypted Google refresh token. See [roles and logins](roles-and-logins.md) and [HTTP auth](../Maple-Sugar-BE/docs/api.md#auth).

## Frontend transports and test data

```mermaid
flowchart LR
  UI["Pages and hooks"] --> Service["Services"]
  Service --> Repo["Repositories"]
  Repo --> Client["API client"]
  Client -->|http| HTTP["Express API"]
  Client -->|mock| Mock["In-memory fixtures"]
  Client -->|hybrid| Split["Route by request path"]
  Split -->|Auth, profile, notifications, schedule, users, roles| HTTP
  Split -->|Other paths| Mock
```

`VITE_API_MODE` selects a browser transport at build time. The API also has a separate, persisted **Production Mode / Test Mode** site setting. In `http` mode both use PostgreSQL. Test mode includes demo devices and scoped records. New device and manual readings use the active mode at first save. A duplicate retry keeps its original mode. See [frontend data modes](frontend.md#data-modes) and [backend data modes](backend.md#live-and-test-data).

## Data flow for a sensor reading

```mermaid
sequenceDiagram
  participant Node as Heltec node
  participant Gateway as Heltec gateway
  participant Pi as Raspberry Pi
  participant API as Express ingest
  participant DB as PostgreSQL
  Node->>Gateway: LoRa weight, battery, or fault
  Gateway->>Pi: USB JSON line with RSSI
  Pi->>API: POST /api/ingest with gateway token
  alt Database reachable
    API->>DB: Record live telemetry and update device health
    API-->>Pi: Accepted readings and device directives
    opt Interval or calibration directive
      Pi->>Gateway: Serial command
      Gateway->>Node: LoRa command
    end
  else Database temporarily unavailable
    API->>API: Spool batch to disk for replay
    API-->>Pi: 202 Buffered
  end
```

Weight is gross pounds. The UI uses the bucket tare when it needs net sap weight. Ambient weather comes from the weather service. See the [ingest contract](../Maple-Sugar-BE/docs/api.md#sensor-ingest) and [calibration workflow](hardware.md#calibration-from-the-app).

## Background work

[Housekeeping](../Maple-Sugar-BE/src/services/housekeeping.js) polls weather every 10 minutes, checks node health and shift reminders every 5 minutes, and checks buffered readings and alert escalations every minute. It first runs these jobs 15 seconds after startup. Reading retention first runs after 5 minutes, then every 6 hours. PostgreSQL is required for normal operation. Redis is a read-through cache and the API falls back to SQL when it is unavailable.
