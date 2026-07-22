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
python manage.py createsuperuser
python manage.py runserver
```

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
