from django.conf import settings
from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models

from apps.common.models import SoftDeleteModel, TimeStampedModel


class Restaurant(SoftDeleteModel):
    owner = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        on_delete=models.CASCADE,
        related_name="restaurants",
    )
    business_profile = models.ForeignKey(
        "users.BusinessProfile",
        on_delete=models.CASCADE,
        related_name="restaurants",
        null=True,
        blank=True,
    )
    name = models.CharField(max_length=200)
    description = models.TextField(blank=True)
    logo = models.ImageField(upload_to="restaurants/logos/", blank=True, null=True)
    cover_image = models.ImageField(upload_to="restaurants/covers/", blank=True, null=True)
    phone = models.CharField(max_length=32, blank=True)
    address = models.CharField(max_length=255)
    city = models.CharField(max_length=100, default="Arba Minch")
    latitude = models.DecimalField(max_digits=9, decimal_places=6)
    longitude = models.DecimalField(max_digits=9, decimal_places=6)
    delivery_radius_km = models.DecimalField(max_digits=6, decimal_places=2, default=5)
    min_order_amount = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    avg_prep_time_minutes = models.PositiveIntegerField(default=30)
    rating = models.DecimalField(max_digits=3, decimal_places=2, default=0)
    rating_count = models.PositiveIntegerField(default=0)
    is_open = models.BooleanField(default=False)
    is_featured = models.BooleanField(default=False)
    is_active = models.BooleanField(default=True)

    class Meta:
        indexes = [
            models.Index(fields=["city", "is_open", "is_active"]),
            models.Index(fields=["name"]),
        ]

    def __str__(self):
        return self.name


class WorkingHour(TimeStampedModel):
    class Weekday(models.IntegerChoices):
        MONDAY = 0, "Monday"
        TUESDAY = 1, "Tuesday"
        WEDNESDAY = 2, "Wednesday"
        THURSDAY = 3, "Thursday"
        FRIDAY = 4, "Friday"
        SATURDAY = 5, "Saturday"
        SUNDAY = 6, "Sunday"

    restaurant = models.ForeignKey(Restaurant, on_delete=models.CASCADE, related_name="working_hours")
    weekday = models.PositiveSmallIntegerField(choices=Weekday.choices)
    opens_at = models.TimeField()
    closes_at = models.TimeField()
    is_closed = models.BooleanField(default=False)

    class Meta:
        unique_together = ("restaurant", "weekday")
        ordering = ["weekday"]


class Coupon(SoftDeleteModel):
    class DiscountType(models.TextChoices):
        PERCENT = "percent", "Percent"
        FIXED = "fixed", "Fixed"
        FREE_DELIVERY = "free_delivery", "Free delivery"

    class FundedBy(models.TextChoices):
        PLATFORM = "platform", "KOKO (platform)"
        RESTAURANT = "restaurant", "Restaurant"

    code = models.CharField(max_length=40, unique=True)
    description = models.CharField(max_length=255, blank=True)
    discount_type = models.CharField(max_length=20, choices=DiscountType.choices)
    discount_value = models.DecimalField(max_digits=10, decimal_places=2)
    min_order_amount = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    max_discount = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    restaurant = models.ForeignKey(
        Restaurant, null=True, blank=True, on_delete=models.CASCADE, related_name="coupons"
    )
    usage_limit = models.PositiveIntegerField(null=True, blank=True)
    used_count = models.PositiveIntegerField(default=0)
    starts_at = models.DateTimeField()
    ends_at = models.DateTimeField()
    is_active = models.BooleanField(default=True)
    per_customer_limit = models.PositiveIntegerField(default=1, help_text="Uses per customer; 0 = unlimited")
    first_order_only = models.BooleanField(default=False)
    is_public = models.BooleanField(default=False, help_text="Show in the app's offers list")
    funded_by = models.CharField(max_length=12, choices=FundedBy.choices, default=FundedBy.PLATFORM)


class City(SoftDeleteModel):
    name = models.CharField(max_length=100, unique=True)
    name_am = models.CharField(max_length=100, blank=True)
    delivery_fee = models.DecimalField(max_digits=10, decimal_places=2, default=25)
    is_active = models.BooleanField(default=True)

    class Meta:
        verbose_name_plural = "cities"


class DeliveryFeeRule(SoftDeleteModel):
    city = models.ForeignKey(City, on_delete=models.CASCADE, related_name="fee_rules")
    min_distance_km = models.DecimalField(max_digits=6, decimal_places=2, default=0)
    max_distance_km = models.DecimalField(max_digits=6, decimal_places=2)
    fee = models.DecimalField(max_digits=10, decimal_places=2)
    is_active = models.BooleanField(default=True)

    class Meta:
        ordering = ["min_distance_km"]


class Promotion(SoftDeleteModel):
    title = models.CharField(max_length=150)
    description = models.TextField(blank=True)
    image = models.ImageField(upload_to="promotions/", blank=True, null=True)
    restaurant = models.ForeignKey(
        Restaurant, null=True, blank=True, on_delete=models.CASCADE, related_name="promotions"
    )
    starts_at = models.DateTimeField()
    ends_at = models.DateTimeField()
    is_active = models.BooleanField(default=True)
    sort_order = models.PositiveIntegerField(default=0)

    # Automatic deal (applied without a code). "none" = banner only.
    class DiscountType(models.TextChoices):
        NONE = "none", "Banner only"
        PERCENT = "percent", "Percent off"
        FIXED = "fixed", "Fixed ETB off"
        FREE_DELIVERY = "free_delivery", "Free delivery"

    title_am = models.CharField(max_length=150, blank=True)
    discount_type = models.CharField(max_length=20, choices=DiscountType.choices, default=DiscountType.NONE)
    discount_value = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    max_discount = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    min_order_amount = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    funded_by = models.CharField(max_length=12, choices=Coupon.FundedBy.choices, default=Coupon.FundedBy.PLATFORM)
    # Happy hour: weekdays 0=Mon..6=Sun (empty = every day) and an optional time window.
    days_of_week = models.JSONField(default=list, blank=True)
    start_time = models.TimeField(null=True, blank=True)
    end_time = models.TimeField(null=True, blank=True)
