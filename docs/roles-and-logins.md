# Roles and logins

## Roles

Three roles, keyed by `roles.id`: 1 Admin, 2 Student, 3 MSS. The matrix lives in two mirrored files that must be changed together:

- Frontend (hides menus and buttons, guards routes): [Frontend permissions](../Maple-Sugar-FE/src/business/permissions.js)
- Backend (the real control): [Backend permissions](../Maple-Sugar-BE/src/business/permissions.js)

| Capability | Admin | Student | MSS |
| --- | :-: | :-: | :-: |
| `view_dashboard` | yes | yes | yes |
| `view_data_table` | yes | yes | yes |
| `export_data` | yes | yes | yes |
| `view_guides` | yes | yes | yes |
| `record_data` | yes | yes | no |
| `view_alerts` | yes | yes | no |
| `resolve_alerts` | yes | yes | no |
| `view_schedule` | yes | yes | no |
| `claim_shift` | yes | yes | no |
| `view_nodes` | yes | yes | no |
| `flag_node` | yes | yes | no |
| `edit_data` | yes | no | no |
| `manage_schedule` | yes | no | no |
| `manage_users` | yes | no | no |
| `deploy_nodes` | yes | no | yes |

`deploy_nodes` is granted to MSS on purpose: the backend comment calls it "Admins and the MSS service account". It gates the Deploy page, gateway registration, and node create/edit/delete.

Admins provision users, manage shifts, and handle sensor recovery. Students collect and record data. MSS members can review and export data and use Deploy. The invite form starts with an expiry four months ahead. Admins can set or clear expiry when managing an account. Bootstrap admins are promoted with no expiry.

## Pages by role

Navigation (`Maple-Sugar-FE/src/routes/navigation.js`) shows an item when the role has its capability. The first visible item is the landing page after sign in.

| Nav label | Route | Capability | Admin | Student | MSS |
| --- | --- | --- | :-: | :-: | :-: |
| The Bush | `/dashboard` | `view_dashboard` | yes | yes | yes |
| Map | `/map` | `view_dashboard` or `view_nodes` | yes | yes | yes |
| Deploy | `/deploy` | `deploy_nodes` | yes | no | yes |
| Schedule | `/schedule` | `view_schedule` | yes | yes | no |
| Collection | `/collection` | `record_data` | yes | yes | no |
| Sugar Woods | `/table` | `view_data_table` | yes | yes | yes |
| Notifications | `/notifications` | `view_alerts` | yes | yes | no |
| Admin | `/admin` | `manage_users` | yes | no | no |
| Profile | `/profile` | none | yes | yes | yes |
| Tutorials | `/tutorials` | `view_guides` | yes | yes | yes |

Also routed: `/nodes/:nodeId` (a tree's detail page, `view_dashboard`), `/feedback` (mock mode only), and the public `/`, `/login`, `/auth/callback`, `/privacy`. Legacy paths redirect (`/input` and `/record` to `/collection`, `/alerts` to `/notifications`, `/data` to `/table`, `/nodes` and `/deployed` to `/deploy`, `/schedule/manage` and `/schedule-admin` to `/schedule`, `/guides` to `/tutorials`).

After sign-in, a remembered route reopens when the role can visit it. The default landing page for all three roles is The Bush (`/dashboard`).

## Real sign-in (API mode)

1. An admin invites the user's email (Admin page, `POST /users/invite`) or the email is in `BOOTSTRAP_ADMIN_EMAILS` (promoted to Admin with no expiry on every API boot).
2. The user clicks "Sign in with Google" (`GET /auth/google`). Only emails whose domain is in `ALLOWED_EMAIL_DOMAINS` (`g.rit.edu,rit.edu` in the example) are accepted.
3. First login links the Google subject to the invited row. Unknown email gives `NOT_PROVISIONED`; inactive or expired gives `ACCOUNT_EXPIRED`; unverified Google email gives `EMAIL_UNVERIFIED`.
4. The `maple_session` access cookie defaults to 15 minutes. The `maple_refresh` cookie defaults to 30 days and rotates through `POST /auth/refresh`. The API re-reads the account on authenticated requests. See [HTTP auth](../Maple-Sugar-BE/docs/api.md#auth).

There is no password login against the real API.

## Mock logins (one per role)

When `VITE_API_MODE=mock`, the login page shows a "Mock data" divider and one button per role: "Continue as Administrator", "Continue as Student", "Continue as MSS Member". `http` and `hybrid` use Google sign-in.

How it works:

- `demoAccounts()` in `Maple-Sugar-FE/src/services/authService.js` walks the seed users in `Maple-Sugar-FE/src/data/fixtures/seed.js` in order and takes the first account per role that passes `isAccountUsable` (active and not expired).
- Clicking a button calls `signIn({ email, password: 'mock' })`. The mock transport (`Maple-Sugar-FE/src/data/transports/mockTransport.js`) accepts any non-empty password for a seeded email, so no real credential is involved.
- Mock edits are in memory. The frontend restores the mock sign-in from browser storage after a reload.
- Seed data in `seed.js` includes a deactivated student (to demonstrate locked accounts) and an MSS account with an expiry date in 2027. Names and emails in the fixtures are placeholders or team members; do not treat them as login credentials for the real API.

To try it:

```bash
cd Maple-Sugar-FE
echo "VITE_API_MODE=mock" > .env.local   # plus VITE_API_BASE_URL=/api if you like
npm run dev
```

Use these to demo each role's view for the sponsor report without a backend.

## Account lifecycle

- `isAccountUsable`: false when `Is_Active` is false or `Account_Expiry` is in the past. Null expiry never expires.
- The Admin page shows status chips (Locked, Expired, "Expires in Nd", No expiry) and lets admins set or clear an end date, change roles, lock, and delete users. An admin cannot demote, deactivate, or delete themselves.
- `Account_Expiry` is a timestamp (date-only values from earlier data were stored as 11:59pm Eastern).
