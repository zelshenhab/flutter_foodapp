# Adam&Eva — Admin dashboard (React)

Replaces the old Flutter admin. Talks to the Node backend (`BACKEND`, routes under `/api/admin`).

## Run locally

```bash
cd ADMIN
npm install
npm run dev            # http://localhost:5173 — uses the production API by default
# or point it at a local backend:
VITE_API_URL=http://localhost:3000/api npm run dev
```

## Deploy (Vercel)

New Vercel project → Root Directory `ADMIN` → framework *Vite* (the included `vercel.json` sets the build).
Optional env var: `VITE_API_URL`.

## First-time setup

1. Run `BACKEND/supabase/migrations/001_admin_dashboard.sql` once in Supabase → SQL editor
   (branches, support tickets, settings columns, `role`/`blocked`).
2. Give yourself access — either
   - `update "User" set role = 'admin' where email = 'you@example.com';`, or
   - set `ADMIN_EMAILS=you@example.com` on the backend (comma-separated).
3. Sign in with that e-mail; the login code arrives by e-mail like in the app.

## What it controls (and how it reaches the app)

| Dashboard | App |
|---|---|
| Orders: status / payment status | Customer's order screen (polls every 8 s) |
| Menu: items, prices, photos, visibility, "popular", categories & their order | Menu (synced every 45 s and on app resume) |
| Promo codes | Cart promo field |
| Customers: name, role, block, bonus points | Profile / loyalty |
| Branches | Branch picker (pickup address) |
| Support | Support form → tickets; replies are e-mailed |
| Settings: maintenance mode, announcement, support contacts, loyalty rules | Whole app (synced every 45 s) |
