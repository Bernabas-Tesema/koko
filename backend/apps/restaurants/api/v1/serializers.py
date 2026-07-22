from rest_framework import serializers

from decimal import Decimal

from apps.restaurants.models import (
    City,
    Coupon,
    Promotion,
    Restaurant,
    WorkingHour,
)


class WorkingHourSerializer(serializers.ModelSerializer):
    class Meta:
        model = WorkingHour
        fields = ("id", "weekday", "opens_at", "closes_at", "is_closed")
        read_only_fields = ("id",)


class RestaurantListSerializer(serializers.ModelSerializer):
    distance_km = serializers.FloatField(read_only=True, required=False)

    class Meta:
        model = Restaurant
        fields = (
            "id",
            "name",
            "description",
            "logo",
            "cover_image",
            "phone",
            "address",
            "city",
            "latitude",
            "longitude",
            "delivery_radius_km",
            "min_order_amount",
            "avg_prep_time_minutes",
            "rating",
            "rating_count",
            "is_open",
            "is_featured",
            "is_active",
            "distance_km",
            "created_at",
        )
        read_only_fields = fields


class RestaurantSerializer(serializers.ModelSerializer):
    working_hours = WorkingHourSerializer(many=True, read_only=True)
    owner_id = serializers.UUIDField(source="owner.id", read_only=True)

    class Meta:
        model = Restaurant
        fields = (
            "id",
            "owner_id",
            "business_profile",
            "name",
            "description",
            "logo",
            "cover_image",
            "phone",
            "address",
            "city",
            "latitude",
            "longitude",
            "delivery_radius_km",
            "min_order_amount",
            "avg_prep_time_minutes",
            "rating",
            "rating_count",
            "is_open",
            "is_featured",
            "is_active",
            "working_hours",
            "created_at",
            "updated_at",
        )
        read_only_fields = (
            "id",
            "owner_id",
            "rating",
            "rating_count",
            "is_featured",
            "created_at",
            "updated_at",
        )


class RestaurantWriteSerializer(serializers.ModelSerializer):
    class Meta:
        model = Restaurant
        fields = (
            "name",
            "description",
            "logo",
            "cover_image",
            "phone",
            "address",
            "city",
            "latitude",
            "longitude",
            "delivery_radius_km",
            "min_order_amount",
            "avg_prep_time_minutes",
            "is_open",
            "is_active",
        )


class RestaurantImageUploadSerializer(serializers.Serializer):
    image = serializers.ImageField()


class DeliveryRadiusSerializer(serializers.Serializer):
    delivery_radius_km = serializers.DecimalField(max_digits=6, decimal_places=2, min_value=Decimal("0.1"))


class WorkingHourBulkSerializer(serializers.Serializer):
    hours = WorkingHourSerializer(many=True)

    def validate_hours(self, value):
        weekdays = [item["weekday"] for item in value]
        if len(weekdays) != len(set(weekdays)):
            raise serializers.ValidationError("Duplicate weekdays are not allowed.")
        return value


class CouponSerializer(serializers.ModelSerializer):
    class Meta:
        model = Coupon
        fields = (
            "id",
            "code",
            "description",
            "discount_type",
            "discount_value",
            "min_order_amount",
            "max_discount",
            "restaurant",
            "usage_limit",
            "used_count",
            "starts_at",
            "ends_at",
            "is_active",
        )
        read_only_fields = ("id", "used_count")


class CitySerializer(serializers.ModelSerializer):
    class Meta:
        model = City
        fields = ("id", "name", "name_am", "delivery_fee", "is_active")


class PromotionSerializer(serializers.ModelSerializer):
    class Meta:
        model = Promotion
        fields = (
            "id",
            "title",
            "description",
            "image",
            "restaurant",
            "starts_at",
            "ends_at",
            "is_active",
            "sort_order",
        )
