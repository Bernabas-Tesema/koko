import os

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.development")

try:
    from celery import Celery
except ImportError:  # pragma: no cover - optional for local manage.py without Celery
    app = None
else:
    app = Celery("koko_delivery")
    app.config_from_object("django.conf:settings", namespace="CELERY")
    app.autodiscover_tasks()
