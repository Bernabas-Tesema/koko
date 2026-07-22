from rest_framework import serializers

from apps.categories.models import Category
from apps.core.models import AppSetting
from apps.drivers.models import DriverProfile
from apps.notifications.models import Notification
from apps.orders.models import Order
from apps.payments.models import Payment
from apps.restaurants.models import City, Coupon, DeliveryFeeRule, Promotion, Restaurant
from apps.users.models import BusinessProfile, CustomerProfile, User


class AdminUserSerializer(serializers.ModelSerializer):
    role = serializers.CharField(source="role_code", read_only=True)

    class Meta:
        model = User
        fields = (
            "id",
            "full_name",
            "phone",
            "email",
            "role",
            "status",
            "is_active",
            "created_at",
        )


class AdminCustomerSerializer(serializers.ModelSerializer):
    user = AdminUserSerializer(read_only=True)

    class Meta:
        model = CustomerProfile
        fields = ("id", "user", "default_city", "date_of_birth", "gender", "created_at")


class AdminBusinessSerializer(serializers.ModelSerializer):
    user = AdminUserSerializer(read_only=True)

    class Meta:
        model = BusinessProfile
        fields = (
            "id",
            "user",
            "business_name",
            "owner_name",
            "business_type",
            "tin_number",
            "address",
            "approval_status",
            "rejection_reason",
            "approved_at",
            "created_at",
        )


class AdminDriverSerializer(serializers.ModelSerializer):
    user = AdminUserSerializer(read_only=True)

    class Meta:
        model = DriverProfile
        fields = (
            "id",
            "user",
            "vehicle_type",
            "plate_number",
            "national_id",
            "status",
            "rejection_reason",
            "rating",
            "total_deliveries",
            "approved_at",
            "created_at",
        )


class AdminRestaurantSerializer(serializers.ModelSerializer):
    class Meta:
        model = Restaurant
        fields = (
            "id",
            "name",
            "owner",
            "city",
            "address",
            "is_open",
            "is_featured",
            "is_active",
            "rating",
            "created_at",
        )


class AdminOrderSerializer(serializers.ModelSerializer):
    class Meta:
        model = Order
        fields = (
            "id",
            "order_number",
            "customer",
            "restaurant",
            "driver",
            "status",
            "total_amount",
            "created_at",
            "delivered_at",
        )


class AdminPaymentSerializer(serializers.ModelSerializer):
    class Meta:
        model = Payment
        fields = (
            "id",
            "order",
            "method",
            "status",
            "amount",
            "currency",
            "receipt_number",
            "paid_at",
            "created_at",
        )


class AdminCategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = Category
        fields = ("id", "name", "name_am", "slug", "icon", "description", "is_active", "sort_order")


class AdminCouponSerializer(serializers.ModelSerializer):
    class Meta:
        model = Coupon
        fields = "__all__"


class AdminPromotionSerializer(serializers.ModelSerializer):
    class Meta:
        model = Promotion
        fields = "__all__"


class AdminCitySerializer(serializers.ModelSerializer):
    class Meta:
        model = City
        fields = "__all__"


class AdminDeliveryFeeRuleSerializer(serializers.ModelSerializer):
    class Meta:
        model = DeliveryFeeRule
        fields = "__all__"


class AdminSettingSerializer(serializers.ModelSerializer):
    class Meta:
        model = AppSetting
        fields = ("id", "key", "value", "description", "created_at", "updated_at")


class BroadcastSerializer(serializers.Serializer):
    title = serializers.CharField(max_length=200)
    body = serializers.CharField()
    audience = serializers.ChoiceField(choices=Notification.Audience.choices)
    data = serializers.JSONField(required=False, default=dict)


class RejectSerializer(serializers.Serializer):
    reason = serializers.CharField(required=False, allow_blank=True, default="")


class SuspendSerializer(serializers.Serializer):
    reason = serializers.CharField(required=False, allow_blank=True, default="")
