from rest_framework import serializers

from apps.restaurants.models import Coupon, Promotion
from apps.rewards.models import CustomerGift, Gift


class GiftSerializer(serializers.ModelSerializer):
    food_name = serializers.CharField(source="food.name", read_only=True, default=None)
    restaurant_name = serializers.CharField(source="restaurant.name", read_only=True, default=None)
    is_live = serializers.BooleanField(read_only=True)

    class Meta:
        model = Gift
        fields = [
            "id", "title", "title_am", "message", "message_am", "kind", "value", "max_discount",
            "min_order_amount", "food", "food_name", "restaurant", "restaurant_name", "trigger",
            "milestone_every", "valid_days", "starts_at", "ends_at", "max_grants", "granted_count",
            "send_sms", "is_active", "is_live", "created_at",
        ]
        read_only_fields = ["granted_count", "created_at"]

    def validate(self, attrs):
        kind = attrs.get("kind", getattr(self.instance, "kind", None))
        value = attrs.get("value", getattr(self.instance, "value", 0)) or 0
        food = attrs.get("food", getattr(self.instance, "food", None))
        if kind == Gift.Kind.FREE_ITEM and not food:
            raise serializers.ValidationError({"food": "Choose the free dish."})
        if kind in (Gift.Kind.CREDIT, Gift.Kind.FIXED_OFF, Gift.Kind.PERCENT_OFF) and value <= 0:
            raise serializers.ValidationError({"value": "Value must be greater than 0."})
        if kind == Gift.Kind.PERCENT_OFF and value > 100:
            raise serializers.ValidationError({"value": "A percentage can't exceed 100."})
        return attrs


class CustomerGiftSerializer(serializers.ModelSerializer):
    gift = GiftSerializer(read_only=True)
    customer_name = serializers.CharField(source="customer.user.full_name", read_only=True)
    customer_phone = serializers.CharField(source="customer.user.phone", read_only=True)
    order_number = serializers.CharField(source="order.order_number", read_only=True, default=None)
    is_usable = serializers.BooleanField(read_only=True)

    class Meta:
        model = CustomerGift
        fields = [
            "id", "gift", "status", "remaining_value", "used_value", "expires_at", "note",
            "order_number", "used_at", "is_usable", "customer_name", "customer_phone", "created_at",
        ]


class PublicCouponSerializer(serializers.ModelSerializer):
    restaurant_name = serializers.CharField(source="restaurant.name", read_only=True, default=None)

    class Meta:
        model = Coupon
        fields = [
            "id", "code", "description", "discount_type", "discount_value", "max_discount",
            "min_order_amount", "restaurant", "restaurant_name", "first_order_only", "ends_at",
        ]


class PublicPromotionSerializer(serializers.ModelSerializer):
    restaurant_name = serializers.CharField(source="restaurant.name", read_only=True, default=None)

    class Meta:
        model = Promotion
        fields = [
            "id", "title", "title_am", "description", "image", "discount_type", "discount_value", "max_discount",
            "min_order_amount", "restaurant", "restaurant_name", "start_time", "end_time", "days_of_week", "ends_at",
        ]
