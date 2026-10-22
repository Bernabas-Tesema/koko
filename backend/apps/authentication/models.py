from django.conf import settings
from django.db import models
from django.utils import timezone

from apps.common.models import TimeStampedModel


class OTPVerification(TimeStampedModel):
    class Purpose(models.TextChoices):
        LOGIN = "login", "Login"
        REGISTER = "register", "Register"
        RESET_PASSWORD = "reset_password", "Reset Password"
        VERIFY_PHONE = "verify_phone", "Verify Phone"
        ACTIVATE_ACCOUNT = "activate_account", "Activate Account"

    phone = models.CharField(max_length=32, db_index=True)
    code = models.CharField(max_length=8)
    purpose = models.CharField(max_length=32, choices=Purpose.choices)
    is_used = models.BooleanField(default=False)
    attempts = models.PositiveSmallIntegerField(default=0)
    expires_at = models.DateTimeField()

    @property
    def is_expired(self):
        return timezone.now() >= self.expires_at


class RefreshTokenRecord(TimeStampedModel):
    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="refresh_tokens")
    jti = models.CharField(max_length=64, unique=True)
    token_hash = models.CharField(max_length=128)
    expires_at = models.DateTimeField()
    revoked_at = models.DateTimeField(null=True, blank=True)
    replaced_by = models.CharField(max_length=64, blank=True)
    user_agent = models.TextField(blank=True)
    ip_address = models.GenericIPAddressField(null=True, blank=True)

    @property
    def is_revoked(self):
        return self.revoked_at is not None
