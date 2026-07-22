from django.conf import settings
from django.db import models

from apps.common.models import SoftDeleteModel, TimeStampedModel


class Notification(SoftDeleteModel):
    class Audience(models.TextChoices):
        CUSTOMER = "customer", "Customer"
        BUSINESS = "business", "Business"
        DRIVER = "driver", "Driver"
        ADMIN = "admin", "Admin"
        ALL = "all", "All"

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.CASCADE,
        related_name="notifications",
    )
    audience = models.CharField(max_length=20, choices=Audience.choices, default=Audience.CUSTOMER)
    title = models.CharField(max_length=200)
    body = models.TextField()
    data = models.JSONField(default=dict, blank=True)
    is_read = models.BooleanField(default=False)
    read_at = models.DateTimeField(null=True, blank=True)
    fcm_sent = models.BooleanField(default=False)

    class Meta:
        ordering = ["-created_at"]


class BroadcastNotification(TimeStampedModel):
    title = models.CharField(max_length=200)
    body = models.TextField()
    audience = models.CharField(max_length=20, choices=Notification.Audience.choices)
    created_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, on_delete=models.SET_NULL, null=True, related_name="broadcasts"
    )
    data = models.JSONField(default=dict, blank=True)
    sent_count = models.PositiveIntegerField(default=0)
