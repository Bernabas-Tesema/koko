from pathlib import Path

import environ

BASE_DIR = Path(__file__).resolve().parent.parent.parent

env = environ.Env(
    DEBUG=(bool, False),
    JWT_ACCESS_MINUTES=(int, 30),
    JWT_REFRESH_DAYS=(int, 7),
    TAX_RATE=(float, 0.05),
    SERVICE_FEE=(float, 10),
    DEFAULT_DELIVERY_FEE=(float, 25),
    OTP_EXPIRY_MINUTES=(int, 5),
    OTP_RESEND_COOLDOWN_SECONDS=(int, 60),
    OTP_MAX_SEND_PER_HOUR=(int, 5),
)

environ.Env.read_env(BASE_DIR / ".env")

SECRET_KEY = env("SECRET_KEY", default="insecure-dev-key-change-me")
DEBUG = env("DEBUG")
ALLOWED_HOSTS = env.list("ALLOWED_HOSTS", default=["localhost", "127.0.0.1"])

INSTALLED_APPS = [
    "daphne",
    "jazzmin",  # must be before django.contrib.admin
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
    # Third party
    "rest_framework",
    "rest_framework_simplejwt",
    "rest_framework_simplejwt.token_blacklist",
    "drf_spectacular",
    "django_filters",
    "corsheaders",
    "django_celery_beat",
    "channels",
    "storages",
    # Local
    "apps.common",
    "apps.core",
    "apps.users",
    "apps.authentication",
    "apps.categories",
    "apps.restaurants",
    "apps.foods",
    "apps.cart",
    "apps.orders",
    "apps.payments",
    "apps.drivers",
    "apps.notifications",
    "apps.reviews",
    "apps.analytics",
    "apps.support",
    "apps.dashboard",
    "apps.rewards",
]

MIDDLEWARE = [
    "django.middleware.security.SecurityMiddleware",
    "whitenoise.middleware.WhiteNoiseMiddleware",
    "corsheaders.middleware.CorsMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "django.middleware.locale.LocaleMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
    "apps.common.middleware.RequestLoggingMiddleware",
    "apps.common.middleware.AuditMiddleware",
]

ROOT_URLCONF = "config.urls"
WSGI_APPLICATION = "config.wsgi.application"
ASGI_APPLICATION = "config.asgi.application"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [BASE_DIR / "templates"],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.debug",
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
                "django.template.context_processors.i18n",
            ],
        },
    },
]

DATABASES = {
    "default": env.db(
        "DATABASE_URL",
        default=f"sqlite:///{BASE_DIR / 'db.sqlite3'}",
    )
}

AUTH_USER_MODEL = "users.User"

AUTH_PASSWORD_VALIDATORS = [
    {"NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator"},
    {"NAME": "django.contrib.auth.password_validation.MinimumLengthValidator"},
    {"NAME": "django.contrib.auth.password_validation.CommonPasswordValidator"},
    {"NAME": "django.contrib.auth.password_validation.NumericPasswordValidator"},
]

PASSWORD_HASHERS = [
    "django.contrib.auth.hashers.Argon2PasswordHasher",
    "django.contrib.auth.hashers.PBKDF2PasswordHasher",
    "django.contrib.auth.hashers.PBKDF2SHA1PasswordHasher",
]

LANGUAGE_CODE = env("LANGUAGE_CODE", default="en")
LANGUAGES = [
    ("en", "English"),
    ("am", "Amharic"),
]
LOCALE_PATHS = [BASE_DIR / "locale"]
TIME_ZONE = "Africa/Addis_Ababa"
USE_I18N = True
USE_TZ = True

STATIC_URL = "/static/"
STATIC_ROOT = BASE_DIR / "staticfiles"
STATICFILES_STORAGE = "whitenoise.storage.CompressedManifestStaticFilesStorage"

MEDIA_URL = "/media/"
MEDIA_ROOT = BASE_DIR / "media"

DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"

REDIS_URL = env("REDIS_URL", default="redis://127.0.0.1:6379/0")
CELERY_BROKER_URL = env("CELERY_BROKER_URL", default="redis://127.0.0.1:6379/1")
CELERY_RESULT_BACKEND = env("CELERY_RESULT_BACKEND", default="redis://127.0.0.1:6379/2")
CELERY_ACCEPT_CONTENT = ["json"]
CELERY_TASK_SERIALIZER = "json"
CELERY_RESULT_SERIALIZER = "json"
CELERY_TIMEZONE = TIME_ZONE
CELERY_BEAT_SCHEDULE = {
    "process-scheduled-orders": {
        "task": "apps.orders.tasks.process_scheduled_orders",
        "schedule": 60.0,
    },
    "compute-daily-metrics": {
        "task": "apps.analytics.tasks.compute_daily_metrics",
        "schedule": 3600.0,
    },
}

CHANNEL_LAYERS = {
    "default": {
        "BACKEND": "channels_redis.core.RedisChannelLayer",
        "CONFIG": {
            "hosts": [env("CHANNEL_LAYERS_REDIS_URL", default="redis://127.0.0.1:6379/3")],
        },
    }
}

CACHES = {
    "default": {
        "BACKEND": "django.core.cache.backends.redis.RedisCache",
        "LOCATION": REDIS_URL,
    }
}

REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": (
        "rest_framework_simplejwt.authentication.JWTAuthentication",
        "rest_framework.authentication.SessionAuthentication",
    ),
    "DEFAULT_PERMISSION_CLASSES": (
        "apps.authentication.permissions.IsAuthenticatedAndActive",
    ),
    "DEFAULT_FILTER_BACKENDS": (
        "django_filters.rest_framework.DjangoFilterBackend",
        "rest_framework.filters.SearchFilter",
        "rest_framework.filters.OrderingFilter",
    ),
    "DEFAULT_PAGINATION_CLASS": "apps.common.pagination.StandardResultsPagination",
    "PAGE_SIZE": 20,
    "DEFAULT_VERSIONING_CLASS": "rest_framework.versioning.URLPathVersioning",
    "DEFAULT_SCHEMA_CLASS": "drf_spectacular.openapi.AutoSchema",
    "DEFAULT_THROTTLE_CLASSES": [
        "rest_framework.throttling.AnonRateThrottle",
        "rest_framework.throttling.UserRateThrottle",
    ],
    "DEFAULT_THROTTLE_RATES": {
        "anon": "60/min",
        "user": "300/min",
        "otp": "5/min",
        "login": "20/min",
    },
    "EXCEPTION_HANDLER": "apps.common.exceptions.custom_exception_handler",
}

from datetime import timedelta  # noqa: E402

SIMPLE_JWT = {
    "ACCESS_TOKEN_LIFETIME": timedelta(minutes=env("JWT_ACCESS_MINUTES")),
    "REFRESH_TOKEN_LIFETIME": timedelta(days=env("JWT_REFRESH_DAYS")),
    "ROTATE_REFRESH_TOKENS": True,
    "BLACKLIST_AFTER_ROTATION": True,
    "UPDATE_LAST_LOGIN": True,
    "AUTH_HEADER_TYPES": ("Bearer",),
}

SPECTACULAR_SETTINGS = {
    "TITLE": "KOKO Delivery API",
    "DESCRIPTION": "Production API for KOKO Delivery — Arba Minch, Ethiopia",
    "VERSION": "1.0.0",
    "SERVE_INCLUDE_SCHEMA": False,
}

CORS_ALLOWED_ORIGINS = env.list(
    "CORS_ALLOWED_ORIGINS",
    default=["http://localhost:3000", "http://127.0.0.1:3000", "http://localhost:5173", "http://127.0.0.1:5173"],
)
CORS_ALLOW_CREDENTIALS = True

CSRF_TRUSTED_ORIGINS = env.list(
    "CSRF_TRUSTED_ORIGINS",
    default=["http://localhost:3000", "http://127.0.0.1:8000"],
)

STORAGE_BACKEND = env("STORAGE_BACKEND", default="local")
if STORAGE_BACKEND == "s3":
    DEFAULT_FILE_STORAGE = "storages.backends.s3boto3.S3Boto3Storage"
    AWS_ACCESS_KEY_ID = env("AWS_ACCESS_KEY_ID", default="")
    AWS_SECRET_ACCESS_KEY = env("AWS_SECRET_ACCESS_KEY", default="")
    AWS_STORAGE_BUCKET_NAME = env("AWS_STORAGE_BUCKET_NAME", default="")
    AWS_S3_REGION_NAME = env("AWS_S3_REGION_NAME", default="us-east-1")
    AWS_DEFAULT_ACL = None
    AWS_QUERYSTRING_AUTH = True

DEFAULT_CITY = env("DEFAULT_CITY", default="Arba Minch")
DEFAULT_COUNTRY = env("DEFAULT_COUNTRY", default="Ethiopia")
DEFAULT_CURRENCY = env("DEFAULT_CURRENCY", default="ETB")
DEFAULT_DELIVERY_FEE = env("DEFAULT_DELIVERY_FEE")
TAX_RATE = env("TAX_RATE")
SERVICE_FEE = env("SERVICE_FEE")
PLATFORM_COMMISSION_RATE = env.float("PLATFORM_COMMISSION_RATE", default=0.15)
OTP_EXPIRY_MINUTES = env("OTP_EXPIRY_MINUTES")
OTP_RESEND_COOLDOWN_SECONDS = env.int("OTP_RESEND_COOLDOWN_SECONDS", default=60)
OTP_MAX_SEND_PER_HOUR = env.int("OTP_MAX_SEND_PER_HOUR", default=5)
SMS_PROVIDER = env("SMS_PROVIDER", default="console")
FIREBASE_CREDENTIALS_FILE = env("FIREBASE_CREDENTIALS_FILE", default="")

# ---------------------------------------------------------------------------
# Django Jazzmin (admin UI)
# ---------------------------------------------------------------------------
JAZZMIN_SETTINGS = {
    "site_title": "KOKO Admin",
    "site_header": "KOKO Delivery",
    "site_brand": "KOKO Delivery",
    "welcome_sign": "Sign in to manage KOKO Delivery",
    "copyright": "KOKO Delivery · Arba Minch",
    "search_model": ["users.User", "orders.Order", "restaurants.Restaurant"],
    "user_avatar": None,
    "topmenu_links": [
        {"name": "Dashboard", "url": "admin:index", "permissions": ["users.view_user"]},
        {"name": "API Docs", "url": "/api/docs/", "new_window": True},
        {"model": "users.User"},
        {"model": "orders.Order"},
    ],
    "show_sidebar": True,
    "navigation_expanded": True,
    "hide_apps": [],
    "hide_models": [],
    "order_with_respect_to": [
        "users",
        "restaurants",
        "foods",
        "orders",
        "drivers",
        "payments",
        "authentication",
        "notifications",
        "analytics",
        "support",
        "categories",
        "cart",
        "core",
        "common",
    ],
    "icons": {
        "auth": "fas fa-users-cog",
        "users.User": "fas fa-user",
        "users.Role": "fas fa-user-tag",
        "users.BusinessProfile": "fas fa-store",
        "users.CustomerProfile": "fas fa-user-friends",
        "restaurants.Restaurant": "fas fa-utensils",
        "foods.FoodItem": "fas fa-hamburger",
        "orders.Order": "fas fa-receipt",
        "drivers.DriverProfile": "fas fa-motorcycle",
        "payments.Payment": "fas fa-credit-card",
        "authentication.OTPVerification": "fas fa-sms",
        "notifications.Notification": "fas fa-bell",
        "categories.Category": "fas fa-list",
        "support.SupportTicket": "fas fa-headset",
        "analytics": "fas fa-chart-line",
    },
    "default_icon_parents": "fas fa-chevron-circle-right",
    "default_icon_children": "fas fa-circle",
    "related_modal_active": True,
    "custom_css": None,
    "custom_js": None,
    "use_google_fonts_cdn": True,
    "show_ui_builder": False,
    "changeform_format": "horizontal_tabs",
    "language_chooser": False,
}

JAZZMIN_UI_TWEAKS = {
    "navbar_small_text": False,
    "footer_small_text": False,
    "body_small_text": False,
    "brand_small_text": False,
    "brand_colour": "navbar-warning",
    "accent": "accent-warning",
    "navbar": "navbar-white navbar-light",
    "no_navbar_border": False,
    "navbar_fixed": True,
    "layout_boxed": False,
    "footer_fixed": False,
    "sidebar_fixed": True,
    "sidebar": "sidebar-dark-warning",
    "sidebar_nav_small_text": False,
    "sidebar_disable_expand": False,
    "sidebar_nav_child_indent": True,
    "sidebar_nav_compact_style": False,
    "sidebar_nav_legacy_style": False,
    "sidebar_nav_flat_style": False,
    "theme": "default",
    "dark_mode_theme": None,
    "button_classes": {
        "primary": "btn-warning",
        "secondary": "btn-secondary",
        "info": "btn-info",
        "warning": "btn-warning",
        "danger": "btn-danger",
        "success": "btn-success",
    },
}

LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "formatters": {
        "verbose": {
            "format": "[{asctime}] {levelname} {name} {message}",
            "style": "{",
        },
    },
    "handlers": {
        "console": {
            "class": "logging.StreamHandler",
            "formatter": "verbose",
        },
        "file": {
            "class": "logging.FileHandler",
            "filename": BASE_DIR / "logs" / "koko.log",
            "formatter": "verbose",
        },
    },
    "root": {
        "handlers": ["console"],
        "level": "INFO",
    },
    "loggers": {
        "django.request": {"handlers": ["console", "file"], "level": "WARNING"},
        "apps": {"handlers": ["console", "file"], "level": "INFO"},
    },
}

Path(BASE_DIR / "logs").mkdir(exist_ok=True)

# ---------------------------------------------------------------------------
# Chapa payments (https://developer.chapa.co)
# ---------------------------------------------------------------------------
CHAPA_SECRET_KEY = env("CHAPA_SECRET_KEY", default="")
CHAPA_WEBHOOK_SECRET = env("CHAPA_WEBHOOK_SECRET", default="")
CHAPA_BASE_URL = env("CHAPA_BASE_URL", default="https://api.chapa.co/v1")
CHAPA_TIMEOUT_SECONDS = env.int("CHAPA_TIMEOUT_SECONDS", default=20)
# Public URL of this API (used to build Chapa callback/return URLs).
PUBLIC_BASE_URL = env("PUBLIC_BASE_URL", default="http://127.0.0.1:8000")
# Deep link the mobile app listens to once the hosted checkout finishes.
APP_PAYMENT_DEEP_LINK = env("APP_PAYMENT_DEEP_LINK", default="koko://payment-result")

# Order lifecycle timers
PAYMENT_TIMEOUT_MINUTES = env.int("PAYMENT_TIMEOUT_MINUTES", default=15)
RESTAURANT_ACCEPT_TIMEOUT_MINUTES = env.int("RESTAURANT_ACCEPT_TIMEOUT_MINUTES", default=10)
MAX_ACTIVE_ORDERS_PER_CUSTOMER = env.int("MAX_ACTIVE_ORDERS_PER_CUSTOMER", default=5)
DRIVER_COD_CASH_LIMIT = env.float("DRIVER_COD_CASH_LIMIT", default=3000)

# SMS (console | afromessage)
AFROMESSAGE_TOKEN = env("AFROMESSAGE_TOKEN", default="")
AFROMESSAGE_SENDER = env("AFROMESSAGE_SENDER", default="")
AFROMESSAGE_IDENTIFIER_ID = env("AFROMESSAGE_IDENTIFIER_ID", default="")
AFROMESSAGE_BASE_URL = env("AFROMESSAGE_BASE_URL", default="https://api.afromessage.com/api")

CELERY_BEAT_SCHEDULE.update(
    {
        "expire-gifts": {
            "task": "apps.rewards.tasks.expire_gifts",
            "schedule": 3600.0,
        },
        "expire-unpaid-orders": {
            "task": "apps.orders.tasks.expire_unpaid_orders",
            "schedule": 60.0,
        },
        "auto-cancel-unaccepted-orders": {
            "task": "apps.orders.tasks.auto_cancel_unaccepted_orders",
            "schedule": 60.0,
        },
    }
)
