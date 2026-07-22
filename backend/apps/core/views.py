from django.db import connection
from django.views.decorators.csrf import csrf_exempt
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny

from apps.common.responses import success_response


def _check_database() -> bool:
    try:
        connection.ensure_connection()
        return True
    except Exception:
        return False


def _check_redis() -> bool | None:
    try:
        from django.conf import settings
        from django.core.cache import cache

        if not getattr(settings, "REDIS_URL", None):
            return None
        cache.set("healthcheck", "ok", 5)
        return cache.get("healthcheck") == "ok"
    except Exception:
        return False


@csrf_exempt
@api_view(["GET"])
@permission_classes([AllowAny])
def health_check(request):
    db_ok = _check_database()
    redis_ok = _check_redis()
    payload = {
        "status": "ok" if db_ok else "degraded",
        "database": db_ok,
    }
    if redis_ok is not None:
        payload["redis"] = redis_ok
    status_code = 200 if db_ok else 503
    return success_response(payload, status=status_code)
