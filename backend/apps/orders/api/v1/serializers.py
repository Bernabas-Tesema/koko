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
        fields = ("id", "method", "status", "amount", "currency", "paid_at", "receipt_number")


class OrderListSerializer(serializers.ModelSerializer):
    restaurant_name = serializers.CharField(source="restaurant.name", read_only=True)
    item_count = serializers.SerializerMethodField()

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

    class Meta:
        model = Order
        fields = (
            "id",
            "order_number",
            "customer",
            "customer_name",
            "restaurant",
            "restaurant_name",
            "driver",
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


class CheckoutSerializer(serializers.Serializer):
    payment_method = serializers.ChoiceField(choices=Payment.Method.choices)
    scheduled_for = serializers.DateTimeField(required=False, allow_null=True)
    lat = serializers.FloatField(required=False, allow_null=True)
    lng = serializers.FloatField(required=False, allow_null=True)
    notes = serializers.CharField(required=False, allow_blank=True, default="")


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
