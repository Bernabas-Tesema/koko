try:
    from .celery import app as celery_app
except ImportError:  # Celery not installed in this interpreter (e.g. system Python)
    celery_app = None

__all__ = ("celery_app",)
