from decimal import Decimal

from django.conf import settings
from django.db import models
from django.utils import timezone

from apps.common.models import SoftDeleteModel


class FundedBy(models.TextChoices):
    """Who pays for a discount. Restaurant-funded discounts reduce the restaurant payout."""

    PLATFORM = "platform", "KOKO (platform)"
    RESTAURANT = "restaurant", "Restaurant"


class Gift(SoftDeleteModel):
    """A gift campaign the admin defines. Customers receive personal copies (CustomerGift)."""

    class Kind(models.TextChoices):
        CREDIT = "credit", "Credit (ETB, can span several orders)"
        PERCENT_OFF = "percent_off", "Percent off one order"
        FIXED_OFF = "fixed_off", "Fixed ETB off one order"
        FREE_DELIVERY = "free_delivery", "Free delivery on one order"
        FREE_ITEM = "free_item", "Free dish with an order"

    class Trigger(models.TextChoices):
        MANUAL = "manual", "Sent by admin"
        WELCOME = "welcome", "New customer sign-up"
        MILESTONE = "milestone", "Every N delivered orders"
        REFERRAL = "referral", "Friend's first delivered order (to the inviter)"

    title = models.CharField(max_length=120)
    title_am = models.CharField(max_length=120, blank=True)
    message = models.CharField(max_length=255, blank=True)
    message_am = models.CharField(max_length=255, blank=True)
    kind = models.CharField(max_length=20, choices=Kind.choices)
    value = models.DecimalField(
        max_digits=10, decimal_places=2, default=0, help_text="ETB for credit/fixed, % for percent_off"
    )
    max_discount = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    min_order_amount = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    food = models.ForeignKey(
        "foods.FoodItem", null=True, blank=True, on_delete=models.SET_NULL, related_name="gift_campaigns"
    )
    restaurant = models.ForeignKey(
        "restaurants.Restaurant", null=True, blank=True, on_delete=models.CASCADE, related_name="gift_campaigns"
    )
    trigger = models.CharField(max_length=20, choices=Trigger.choices, default=Trigger.MANUAL)
    milestone_every = models.PositiveIntegerField(default=10, help_text="For milestone gifts")
    valid_days = models.PositiveIntegerField(default=30, help_text="Days a received gift stays usable")
    starts_at = models.DateTimeField(default=timezone.now)
    ends_at = models.DateTimeField(null=True, blank=True)
    max_grants = models.PositiveIntegerField(null=True, blank=True, help_text="Budget cap; empty = unlimited")
    granted_count = models.PositiveIntegerField(default=0)
    send_sms = models.BooleanField(default=True)
    is_active = models.BooleanField(default=True)

    class Meta:
        ordering = ["-created_at"]

    def __str__(self):
        return self.title

    @property
    def is_live(self):
        now = timezone.now()
        return (
            self.is_active
            and self.starts_at <= now
            and (self.ends_at is None or self.ends_at >= now)
            and (self.max_grants is None or self.granted_count < self.max_grants)
        )


class CustomerGift(SoftDeleteModel):
    """A gift in one customer's account."""

    class Status(models.TextChoices):
        AVAILABLE = "available", "Available"
        RESERVED = "reserved", "Reserved on an order"
        USED = "used", "Used"
        EXPIRED = "expired", "Expired"
        REVOKED = "revoked", "Revoked"

    gift = models.ForeignKey(Gift, on_delete=models.PROTECT, related_name="grants")
    customer = models.ForeignKey("users.CustomerProfile", on_delete=models.CASCADE, related_name="gifts")
    status = models.CharField(max_length=12, choices=Status.choices, default=Status.AVAILABLE, db_index=True)
    remaining_value = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    expires_at = models.DateTimeField(null=True, blank=True)
    note = models.CharField(max_length=255, blank=True)
    granted_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, null=True, blank=True, on_delete=models.SET_NULL, related_name="+"
    )
    order = models.ForeignKey(
        "orders.Order", null=True, blank=True, on_delete=models.SET_NULL, related_name="gift_uses"
    )
    used_value = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    used_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ["-created_at"]

    @property
    def is_usable(self):
        if self.status != self.Status.AVAILABLE:
            return False
        if self.expires_at and self.expires_at < timezone.now():
            return False
        if self.gift.kind == Gift.Kind.CREDIT and self.remaining_value <= Decimal("0"):
            return False
        return True


class CouponRedemption(SoftDeleteModel):
    """One use of a coupon by a customer, so per-customer limits can be enforced and undone."""

    coupon = models.ForeignKey("restaurants.Coupon", on_delete=models.CASCADE, related_name="redemptions")
    customer = models.ForeignKey("users.CustomerProfile", on_delete=models.CASCADE, related_name="coupon_redemptions")
    order = models.OneToOneField("orders.Order", on_delete=models.CASCADE, related_name="coupon_redemption")
    amount = models.DecimalField(max_digits=10, decimal_places=2, default=0)
