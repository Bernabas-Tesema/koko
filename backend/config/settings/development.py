from .base import *  # noqa: F401,F403

DEBUG = True

_channel_redis = env("CHANNEL_LAYERS_REDIS_URL", default=REDIS_URL)

# Use Redis from Docker when available; otherwise fall back for bootstrapping.
try:
    import redis

    _client = redis.from_url(REDIS_URL)
    _client.ping()
except Exception:
    CACHES = {"default": {"BACKEND": "django.core.cache.backends.locmem.LocMemCache"}}
    CHANNEL_LAYERS = {"default": {"BACKEND": "channels.layers.InMemoryChannelLayer"}}
    CELERY_TASK_ALWAYS_EAGER = True
else:
    CACHES = {
        "default": {
            "BACKEND": "django.core.cache.backends.redis.RedisCache",
            "LOCATION": REDIS_URL,
        }
    }
    CHANNEL_LAYERS = {
        "default": {
            "BACKEND": "channels_redis.core.RedisChannelLayer",
            "CONFIG": {"hosts": [_channel_redis]},
        }
    }
