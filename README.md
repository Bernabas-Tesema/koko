# KOKO Delivery

Food delivery for Arba Minch, in English and Amharic (አማርኛ). There are three parts:

| Part | Folder | What it is |
|---|---|---|
| Mobile app | `lib/` (Flutter) | Customer, courier (driver) and restaurant apps in one build. The role comes from the login. |
| Backend | `backend/` (Django + DRF) | REST API, Chapa payments, SMS, order lifecycle, payouts. |
| Admin console | `admin-web/` (React + Vite) | Operations dashboard for the KOKO team. |

## Quick start

### 1. Backend

```bash
cd backend
python -m venv .venv && source .venv/bin/activate
pip install -r requirements/dev.txt
cp .env.example .env            # set CHAPA_SECRET_KEY, AFROMESSAGE_* for real payments/SMS
python manage.py migrate
python manage.py seed_demo_data # demo restaurants, menus, couriers, customers
python manage.py runserver 0.0.0.0:8000
```

Celery beat runs the timers: unpaid orders expire, and orders a restaurant hasn't accepted are auto-cancelled.

```bash
celery -A config worker -B -l info
```

### 2. Mobile app

```bash
flutter pub get
# Android emulator reaches your computer at 10.0.2.2
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```

When you sign in with an account from the API, the app uses live data for every role. The built-in demo accounts (see `lib/providers/auth_provider.dart`) still run offline on sample data.

### 3. Admin console

```bash
cd admin-web
npm install
npm run dev     # http://localhost:3000, proxies /api to :8000
```

## Demo logins (after `seed_demo_data`)

| Role | Phone | Password |
|---|---|---|
| Admin | 0979858938 | 12341234 |
| Restaurants | +251911010001 … +251911010008 | demo1234 |
| Couriers | +251913020001 … | demo1234 |
| Customers | +251922030001 … | demo1234 |

Coupon: `KOKO20` (20% off).

## How an order flows

1. **Customer checkout.** The server re-prices the cart, including add-ons, so the client never sets prices. It checks that the restaurant is open, items are in stock, the minimum order is met and the customer is under the active-order limit.
2. **Pay with Chapa** (telebirr, CBE Birr, M-Pesa, Amole, card) **or cash on delivery.**
   - Online orders stay `awaiting_payment`, and the restaurant doesn't see them yet.
   - Payment is always re-verified with Chapa's API, whether it arrives through the callback, the webhook, or the app returning via `koko://payment-result`. Amount mismatches are rejected.
3. **Confirmation.** Once confirmed, the customer gets an SMS with the order number (`KK…`) and a 4-digit delivery PIN, and the restaurant is notified.
4. **Restaurant side.** The restaurant accepts and prepares the order, then marks it ready. Nearby couriers then get the offer.
5. **Courier side.** The courier claims the offer, picks it up and delivers it. The customer's PIN is required to complete delivery. For cash orders, the courier sees the amount to collect.
6. **Settlement.** On delivery the commission is split, and the restaurant and courier wallets are credited. Couriers holding too much cash can't claim new orders until they settle.
7. **Cancellations.** Cancelling or rejecting an order restores stock and refunds Chapa payments automatically.

## Languages

- **Mobile app.** Strings are written in English and wrapped in `tr()`. Translations are in `lib/core/i18n/am.dart`. The EN/አማ switch is on the home screen and in the profile tab, and the choice is saved. Amharic uses the bundled Noto Sans Ethiopic font.
- **Backend.** SMS and notifications use each user's saved language (`apps/common/i18n.py`).
- **Admin console.** The admin console has its own EN/አማ switch.
