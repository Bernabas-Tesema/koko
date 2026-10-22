# KOKO Delivery Backend

Production-oriented Django 5 API for the KOKO food delivery platform (Arba Minch, Ethiopia).

## Stack

- Django 5 + Django REST Framework
- PostgreSQL (SQLite for local/dev)
- Redis (cache, Celery, Channels)
- Celery + Beat
- Django Channels (WebSocket GPS tracking)
- JWT (SimpleJWT) + refresh rotation
- drf-spectacular (Swagger / ReDoc)
- Docker Compose + Nginx + Gunicorn/Daphne

## Quick start (local)

```bash
cd backend
python -m venv .venv
.venv\Scripts\activate          # Windows
pip install -r requirements/base.txt -r requirements/dev.txt

# Start PostgreSQL (and optionally Redis) in Docker
docker compose up -d db

# .env uses:
# DATABASE_URL=postgres://koko:koko_secret@127.0.0.1:5435/koko_delivery

python manage.py migrate
python manage.py seed_roles
python manage.py seed_demo_accounts   # optional local demo users
# or: python manage.py createsuperuser
python manage.py runserver
```

### Admin ↔ Flutter auth contract

| Action | Endpoint |
|--------|----------|
| Issue restaurant owner | `POST /api/v1/admin/businesses/issue/` |
| Issue driver | `POST /api/v1/admin/drivers/issue/` |
| Resend activation OTP | `POST /api/v1/admin/users/<id>/resend-activation/` or `POST /api/v1/auth/otp/resend/` with `purpose=activate_account` |
| Verify activation OTP | `POST /api/v1/auth/otp/verify/` (`purpose=activate_account`) |
| Set first password | `POST /api/v1/auth/password/activate/` |
| Approve business / driver | `POST /api/v1/admin/businesses/<id>/approve/` · `.../drivers/<id>/approve/` |

Login returns Flutter-facing `user.role` (`admin`, `business_owner`, `delivery_driver`, `customer`) plus DB `role_code`.

Demo phones (after `seed_demo_accounts`): admin `0979858938`/`12341234`, customer `0911223344`/`12345678`, restaurant `0911000000` and driver `0913261014` (activate via OTP then set password).

API docs: http://127.0.0.1:8000/api/docs/  
Health: http://127.0.0.1:8000/api/v1/health/

## Docker

```bash
docker compose up --build
```

## API versioning

All REST endpoints live under `/api/v1/` — auth, customers, business, restaurants, foods, cart, orders, payments, drivers, reviews, favorites, notifications, support, admin, settings, analytics.

## WebSockets

- `ws/tracking/<order_id>/?token=<jwt>`
- `ws/drivers/gps/?token=<jwt>`

Drivers should push GPS about every 5 seconds; location history is persisted.

## Tests

```bash
pytest
```

## Roles

`super_admin`, `business_owner`, `delivery_driver`, `customer`
