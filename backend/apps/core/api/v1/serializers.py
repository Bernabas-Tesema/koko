from rest_framework import serializers

from apps.core.models import AppSetting

SENSITIVE_KEY_FRAGMENTS = ("secret", "password", "token", "private", "api_key", "credential")


def is_sensitive_key(key: str) -> bool:
    lowered = key.lower()
    return any(fragment in lowered for fragment in SENSITIVE_KEY_FRAGMENTS)


class AppSettingSerializer(serializers.ModelSerializer):
    class Meta:
        model = AppSetting
        fields = ("id", "key", "value", "description", "created_at", "updated_at")
        read_only_fields = ("id", "created_at", "updated_at")


class AppSettingPublicSerializer(serializers.ModelSerializer):
    class Meta:
        model = AppSetting
        fields = ("key", "value", "description")
