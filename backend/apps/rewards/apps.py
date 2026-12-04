from django.apps import AppConfig


class RewardsConfig(AppConfig):
    default_auto_field = "django.db.models.BigAutoField"
    name = "apps.rewards"
    label = "rewards"
    verbose_name = "Gifts & rewards"

    def ready(self):
        from apps.rewards import signals  # noqa: F401
