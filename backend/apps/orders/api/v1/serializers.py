from rest_framework import serializers

from apps.orders.models import Order, OrderItem, OrderStatusHistory
from apps.payments.models import Payment


class OrderItemSerializer(serializers.ModelSerializer):
    class Meta:
        model = OrderItem
        fields = (
            "id",
            "food",
            "food_name",
            "unit_price",
            "quantity",
            "customizations",
            "line_total",
        )


class OrderStatusHistorySerializer(serializers.ModelSerializer):
    changed_by_name = serializers.CharField(source="changed_by.full_name", read_only=True, default=None)

    class Meta:
        model = OrderStatusHistory
        fields = ("id", "status", "note", "changed_by", "changed_by_name", "created_at")


class PaymentBriefSerializer(serializers.ModelSerializer):
    class Meta:
        model = Payment
        fields = (
            "id",
            "method",
            "status",
            "amount",
            "currency",
            "paid_at",
            "receipt_number",
            "checkout_url",
            "failure_reason",
            "refund_amount",
            "refunded_at",
        )


class OrderListSerializer(serializers.ModelSerializer):
    restaurant_name = serializers.CharField(source="restaurant.name", read_only=True)
    item_count = serializers.SerializerMethodField()
    payment_method = serializers.CharField(source="payment.method", read_only=True, default=None)
    payment_status = serializers.CharField(source="payment.status", read_only=True, default=None)

    class Meta:
        model = Order
        fields = (
            "id",
            "order_number",
            "restaurant",
            "restaurant_name",
            "status",
            "total_amount",
            "item_count",
            "payment_method",
            "payment_status",
            "scheduled_for",
            "created_at",
        )

    def get_item_count(self, obj):
        return obj.items.count()


class OrderSerializer(serializers.ModelSerializer):
    items = OrderItemSerializer(many=True, read_only=True)
    status_history = OrderStatusHistorySerializer(many=True, read_only=True)
    payment = PaymentBriefSerializer(read_only=True)
    restaurant_name = serializers.CharField(source="restaurant.name", read_only=True)
    customer_name = serializers.CharField(source="customer.user.full_name", read_only=True)
    customer_phone = serializers.CharField(source="customer.user.phone", read_only=True)
    restaurant_phone = serializers.CharField(source="restaurant.phone", read_only=True)
    restaurant_latitude = serializers.DecimalField(
        source="restaurant.latitude", max_digits=9, decimal_places=6, read_only=True
    )
    restaurant_longitude = serializers.DecimalField(
        source="restaurant.longitude", max_digits=9, decimal_places=6, read_only=True
    )
    driver_name = serializers.SerializerMethodField()
    driver_phone = serializers.SerializerMethodField()
    driver_location = serializers.SerializerMethodField()
    driver_vehicle = serializers.SerializerMethodField()
    delivery_pin = serializers.SerializerMethodField()
    can_cancel = serializers.SerializerMethodField()

    class Meta:
        model = Order
        fields = (
            "id",
            "order_number",
            "customer",
            "customer_name",
            "customer_phone",
            "restaurant",
            "restaurant_name",
            "restaurant_phone",
            "restaurant_latitude",
            "restaurant_longitude",
            "driver",
            "driver_name",
            "driver_phone",
            "driver_location",
            "driver_vehicle",
            "delivery_pin",
            "can_cancel",
            "confirmed_at",
            "cancelled_by",
            "status",
            "delivery_address",
            "delivery_latitude",
            "delivery_longitude",
            "subtotal",
            "discount_amount",
            "delivery_fee",
            "tax_amount",
            "service_fee",
            "total_amount",
            "coupon_code",
            "notes",
            "scheduled_for",
            "accepted_at",
            "prepared_at",
            "picked_up_at",
            "delivered_at",
            "cancelled_at",
            "cancellation_reason",
            "items",
            "status_history",
            "payment",
            "created_at",
            "updated_at",
        )

    def _role(self):
        request = self.context.get("request")
        return getattr(getattr(request, "user", None), "role_code", None)

    def get_driver_name(self, obj):
        return obj.driver.user.full_name if obj.driver_id else None

    def get_driver_phone(self, obj):
        return obj.driver.user.phone if obj.driver_id else None

    def get_driver_location(self, obj):
        """Live courier position while the order is out (hidden after delivery)."""
        d = obj.driver if obj.driver_id else None
        if not d or d.current_latitude is None or obj.status in ("delivered", "cancelled", "rejected"):
            return None
        return {"lat": float(d.current_latitude), "lng": float(d.current_longitude)}

    def get_driver_vehicle(self, obj):
        d = obj.driver if obj.driver_id else None
        if not d:
            return None
        return {
            "type": getattr(d, "vehicle_type", "") or "",
            "plate": getattr(d, "plate_number", "") or getattr(d, "vehicle_plate", "") or "",
            "rating": float(getattr(d, "rating", 0) or 0),
        }

    def get_delivery_pin(self, obj):
        # Only the customer (and admins) may see the proof-of-delivery PIN.
        return obj.delivery_pin if self._role() in ("customer", "super_admin") else None

    def get_can_cancel(self, obj):
        from apps.orders.services import CUSTOMER_CANCELLABLE

        return obj.status in CUSTOMER_CANCELLABLE


class CheckoutSerializer(serializers.Serializer):
    payment_method = serializers.ChoiceField(choices=Payment.Method.choices)
    scheduled_for = serializers.DateTimeField(required=False, allow_null=True)
    lat = serializers.FloatField(required=False, allow_null=True)
    lng = serializers.FloatField(required=False, allow_null=True)
    notes = serializers.CharField(required=False, allow_blank=True, default="")
    address_id = serializers.UUIDField(required=False, allow_null=True)


class CancelOrderSerializer(serializers.Serializer):
    reason = serializers.CharField(required=False, allow_blank=True, default="")


class UpdateOrderStatusSerializer(serializers.Serializer):
    BUSINESS_STATUSES = (
        Order.Status.ACCEPTED,
        Order.Status.PREPARING,
        Order.Status.READY,
        Order.Status.REJECTED,
        Order.Status.CANCELLED,
    )
    status = serializers.ChoiceField(choices=[(s, s) for s in BUSINESS_STATUSES])
    note = serializers.CharField(required=False, allow_blank=True, default="")

    def validate(self, attrs):
        if attrs.get("status") == Order.Status.REJECTED and not (attrs.get("note") or "").strip():
            raise serializers.ValidationError({"note": "Rejection reason is required."})
        return attrs
