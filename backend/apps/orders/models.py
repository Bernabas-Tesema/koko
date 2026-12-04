from django.conf import settings
from django.db import models
from django.utils import timezone

from apps.common.models import SoftDeleteModel, TimeStampedModel


class Order(SoftDeleteModel):
    class Status(models.TextChoices):
        AWAITING_PAYMENT = "awaiting_payment", "Awaiting Payment"
        PENDING = "pending", "Pending"
        ACCEPTED = "accepted", "Accepted"
        PREPARING = "preparing", "Preparing"
        READY = "ready", "Ready"
        DRIVER_ASSIGNED = "driver_assigned", "Driver Assigned"
        DRIVER_ACCEPTED = "driver_accepted", "Driver Accepted"
        ARRIVED_AT_RESTAURANT = "arrived_at_restaurant", "Arrived at Restaurant"
        PICKED_UP = "picked_up", "Picked Up"
        ON_THE_WAY = "on_the_way", "On The Way"
        ARRIVED_AT_CUSTOMER = "arrived_at_customer", "Arrived at Customer"
        DELIVERED = "delivered", "Delivered"
        CANCELLED = "cancelled", "Cancelled"
        REJECTED = "rejected", "Rejected"
        REFUNDED = "refunded", "Refunded"

    order_number = models.CharField(max_length=32, unique=True, db_index=True)
    customer = models.ForeignKey(
        "users.CustomerProfile", on_delete=models.PROTECT, related_name="orders"
    )
    restaurant = models.ForeignKey(
        "restaurants.Restaurant", on_delete=models.PROTECT, related_name="orders"
    )
    driver = models.ForeignKey(
        "drivers.DriverProfile",
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="orders",
    )
    status = models.CharField(max_length=32, choices=Status.choices, default=Status.PENDING)
    delivery_address = models.CharField(max_length=255)
    delivery_latitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    delivery_longitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    subtotal = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    discount_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    delivery_fee = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    tax_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    service_fee = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    total_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    coupon_code = models.CharField(max_length=40, blank=True)
    # Discount detail. discount_amount = everything the customer saved.
    food_discount = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    delivery_discount = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    credit_used = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    restaurant_funded_discount = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    discount_breakdown = models.JSONField(default=list, blank=True)
    notes = models.TextField(blank=True)
    scheduled_for = models.DateTimeField(null=True, blank=True)
    accepted_at = models.DateTimeField(null=True, blank=True)
    prepared_at = models.DateTimeField(null=True, blank=True)
    picked_up_at = models.DateTimeField(null=True, blank=True)
    delivered_at = models.DateTimeField(null=True, blank=True)
    cancelled_at = models.DateTimeField(null=True, blank=True)
    cancellation_reason = models.TextField(blank=True)
    delivery_pin = models.CharField(
        max_length=8,
        blank=True,
        help_text="Optional proof-of-delivery PIN shown to the customer",
    )
    failed_delivery_reason = models.TextField(blank=True)
    confirmed_at = models.DateTimeField(
        null=True, blank=True, help_text="When the order reached the restaurant (paid or COD)"
    )
    cancelled_by = models.CharField(max_length=20, blank=True, help_text="customer/restaurant/driver/admin/system")
    platform_commission = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    restaurant_payout = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    driver_payout = models.DecimalField(max_digits=12, decimal_places=2, default=0)
    is_settled = models.BooleanField(default=False)

    class Meta:
        ordering = ["-created_at"]
        indexes = [
            models.Index(fields=["status", "created_at"]),
            models.Index(fields=["customer", "created_at"]),
            models.Index(fields=["restaurant", "created_at"]),
        ]

    def __str__(self):
        return self.order_number


class OrderItem(TimeStampedModel):
    order = models.ForeignKey(Order, on_delete=models.CASCADE, related_name="items")
    food = models.ForeignKey("foods.FoodItem", on_delete=models.PROTECT)
    food_name = models.CharField(max_length=200)
    unit_price = models.DecimalField(max_digits=10, decimal_places=2)
    quantity = models.PositiveIntegerField(default=1)
    customizations = models.JSONField(default=dict, blank=True)
    line_total = models.DecimalField(max_digits=12, decimal_places=2)

    def __str__(self):
        return f"{self.food_name} x{self.quantity}"


class OrderStatusHistory(TimeStampedModel):
    order = models.ForeignKey(Order, on_delete=models.CASCADE, related_name="status_history")
    status = models.CharField(max_length=32, choices=Order.Status.choices)
    note = models.CharField(max_length=255, blank=True)
    changed_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, null=True, blank=True, on_delete=models.SET_NULL
    )

    class Meta:
        ordering = ["created_at"]
        verbose_name_plural = "order status histories"


class OrderGPSPoint(TimeStampedModel):
    order = models.ForeignKey(Order, on_delete=models.CASCADE, related_name="gps_points")
    driver = models.ForeignKey(
        "drivers.DriverProfile", on_delete=models.CASCADE, related_name="gps_points"
    )
    latitude = models.DecimalField(max_digits=9, decimal_places=6)
    longitude = models.DecimalField(max_digits=9, decimal_places=6)
    speed = models.FloatField(null=True, blank=True)
    heading = models.FloatField(null=True, blank=True)
    recorded_at = models.DateTimeField(default=timezone.now, db_index=True)

    class Meta:
        ordering = ["recorded_at"]
