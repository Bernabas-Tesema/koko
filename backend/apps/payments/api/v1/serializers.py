from rest_framework import serializers

from apps.payments.models import Payment, Transaction


class PaymentInitiateSerializer(serializers.Serializer):
    order_id = serializers.UUIDField()
    method = serializers.ChoiceField(choices=Payment.Method.choices)


class PaymentSerializer(serializers.ModelSerializer):
    order_number = serializers.CharField(source="order.order_number", read_only=True)

    class Meta:
        model = Payment
        fields = (
            "id",
            "order",
            "order_number",
            "method",
            "status",
            "amount",
            "currency",
            "provider_reference",
            "provider_response",
            "paid_at",
            "receipt_number",
            "checkout_url",
            "attempts",
            "failure_reason",
            "refund_amount",
            "refunded_at",
            "created_at",
        )


class TransactionSerializer(serializers.ModelSerializer):
    class Meta:
        model = Transaction
        fields = (
            "id",
            "payment",
            "tx_type",
            "amount",
            "balance_after",
            "reference",
            "metadata",
            "status",
            "created_at",
        )


class ReceiptSerializer(serializers.ModelSerializer):
    order_number = serializers.CharField(source="order.order_number", read_only=True)
    customer_name = serializers.CharField(source="order.customer.user.full_name", read_only=True)
    restaurant_name = serializers.CharField(source="order.restaurant.name", read_only=True)

    class Meta:
        model = Payment
        fields = (
            "id",
            "receipt_number",
            "order_number",
            "customer_name",
            "restaurant_name",
            "method",
            "status",
            "amount",
            "currency",
            "paid_at",
            "provider_reference",
            "created_at",
        )
