# Maple Sugaring frontend

This React and Vite app provides the dashboard, fleet map, collections, schedule, hardware deployment, and administration screens. Install pinned dependencies with `npm ci` and follow the [local setup guide](../docs/setup-development.md) to choose a backend or demo mode.

## Mobile layout preview

Run the app with sample data to explore every role without a backend or Google credentials. From this directory in PowerShell:

```powershell
$env:VITE_API_MODE = 'mock'
npm run dev -- --host 127.0.0.1 --port 5175 --strictPort
```

Open `http://127.0.0.1:5175`, select **Sign in**, and choose a demo role. Below the wide desktop breakpoint, the mobile view uses bottom navigation and an **All pages** sheet. Resize the window or use the browser's device toolbar to test it.

## Development checks

Run `npm run lint`, `npm test`, and `npm run build` from this directory. See the [frontend guide](../docs/frontend.md) for the route and transport map, [roles and logins](../docs/roles-and-logins.md) for access rules, and the [main README](../README.md) for the rest of the system.
