from django.conf import settings
from django.db import models
from django.utils import timezone

from apps.common.models import SoftDeleteModel, TimeStampedModel


class DriverProfile(SoftDeleteModel):
    class VehicleType(models.TextChoices):
        MOTORCYCLE = "motorcycle", "Motorcycle"
        BICYCLE = "bicycle", "Bicycle"
        CAR = "car", "Car"

    class Status(models.TextChoices):
        PENDING = "pending", "Pending"
        APPROVED = "approved", "Approved"
        REJECTED = "rejected", "Rejected"
        ONLINE = "online", "Online"
        OFFLINE = "offline", "Offline"
        SUSPENDED = "suspended", "Suspended"

    user = models.OneToOneField(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name="driver_profile")
    photo = models.ImageField(upload_to="drivers/photos/", blank=True, null=True)
    driving_license = models.FileField(upload_to="drivers/licenses/", blank=True, null=True)
    national_id = models.CharField(max_length=64, blank=True, default="")
    vehicle_type = models.CharField(max_length=20, choices=VehicleType.choices)
    plate_number = models.CharField(max_length=32)
    vehicle_photo = models.ImageField(upload_to="drivers/vehicles/", blank=True, null=True)
    insurance = models.FileField(upload_to="drivers/insurance/", blank=True, null=True)
    emergency_contact_name = models.CharField(max_length=150)
    emergency_contact_phone = models.CharField(max_length=32)
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.PENDING)
    rejection_reason = models.TextField(blank=True)
    rating = models.DecimalField(max_digits=3, decimal_places=2, default=0)
    rating_count = models.PositiveIntegerField(default=0)
    current_latitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    current_longitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    last_location_at = models.DateTimeField(null=True, blank=True)
    approved_at = models.DateTimeField(null=True, blank=True)
    total_deliveries = models.PositiveIntegerField(default=0)

    def set_online(self):
        self.status = self.Status.ONLINE
        self.save(update_fields=["status", "updated_at"])

    def set_offline(self):
        self.status = self.Status.OFFLINE
        self.save(update_fields=["status", "updated_at"])

    def approve(self):
        from apps.users.models import User

        self.status = self.Status.OFFLINE
        self.approved_at = timezone.now()
        self.user.status = User.Status.ACTIVE
        self.user.save(update_fields=["status", "updated_at"])
        self.save()


class DriverLocationHistory(TimeStampedModel):
    driver = models.ForeignKey(DriverProfile, on_delete=models.CASCADE, related_name="location_history")
    order = models.ForeignKey(
        "orders.Order", null=True, blank=True, on_delete=models.SET_NULL, related_name="driver_locations"
    )
    latitude = models.DecimalField(max_digits=9, decimal_places=6)
    longitude = models.DecimalField(max_digits=9, decimal_places=6)
    speed = models.FloatField(null=True, blank=True)
    heading = models.FloatField(null=True, blank=True)
    recorded_at = models.DateTimeField(default=timezone.now, db_index=True)

    class Meta:
        ordering = ["-recorded_at"]
        verbose_name_plural = "driver location histories"
