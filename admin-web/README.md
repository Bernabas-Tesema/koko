# KOKO Admin (React)

The web console for KOKO operators: live orders, restaurants, drivers, customers,
payments (Chapa), payouts, promotions and support — in **English and Amharic**.

Built with Vite + React 18 + TypeScript + Tailwind, Recharts (charts) and Leaflet/OpenStreetMap (live map).

## Run locally

```bash
# 1. Backend (from ../backend)
python manage.py migrate
python manage.py seed_roles
python manage.py seed_demo_accounts
python manage.py seed_demo_data        # optional: restaurants, drivers, orders
python manage.py runserver

# 2. Admin (this folder)
npm install
npm run dev                            # http://localhost:3000
```

Sign in with the demo admin `0979858938` / `12341234`.

In development Vite proxies `/api` and `/media` to `http://127.0.0.1:8000`
(override with `VITE_API_PROXY`). For production set `VITE_API_URL` to the API
origin, run `npm run build`, serve `dist/`, and add the admin origin to the
backend's `CORS_ALLOWED_ORIGINS` / `CSRF_TRUSTED_ORIGINS`.

## What's inside

| Page | What you can do |
|------|-----------------|
| Dashboard | KPIs, revenue & order trends, live pipeline, payment mix, top restaurants, items needing attention |
| Live map | Active orders (restaurant → customer) and online drivers, refreshed every 10 s |
| Orders | Filter/search, full detail with timeline, force status, cancel (auto-refund), refund (Chapa), assign driver |
| Restaurants / Menu items | Open/close, feature, hide; edit prices, stock, availability |
| Restaurant partners / Drivers | Issue accounts (activation OTP by SMS), approve/reject, suspend/reactivate |
| Customers | Search all users, suspend/reactivate |
| Payments | Chapa & cash payments, refunds, full transaction ledger |
| Payouts | Approve → mark paid, or reject (money returns to the wallet) |
| Driver cash | Cash-on-delivery balances drivers owe; record cash hand-overs |
| Promotions / Coupons / Broadcast | Marketing tools with a push-notification preview |
| Categories, Cities & delivery fees, Settings, Audit log | Platform configuration |

Language switch (EN / አማ) is in the top bar; it also saves the admin's language on the server.
