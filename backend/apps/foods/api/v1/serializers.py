from rest_framework import serializers

from decimal import Decimal

from apps.foods.models import FoodExtra, FoodImage, FoodItem


class FoodImageSerializer(serializers.ModelSerializer):
    class Meta:
        model = FoodImage
        fields = ("id", "image", "is_primary", "sort_order", "created_at")
        read_only_fields = ("id", "created_at")


class FoodExtraSerializer(serializers.ModelSerializer):
    class Meta:
        model = FoodExtra
        fields = ("id", "name", "price", "is_available", "sort_order")
        read_only_fields = ("id",)


class FoodItemSerializer(serializers.ModelSerializer):
    images = FoodImageSerializer(many=True, read_only=True)
    extras = FoodExtraSerializer(many=True, read_only=True)
    effective_price = serializers.DecimalField(max_digits=10, decimal_places=2, read_only=True)
    restaurant_name = serializers.CharField(source="restaurant.name", read_only=True)
    category_name = serializers.CharField(source="category.name", read_only=True)

    class Meta:
        model = FoodItem
        fields = (
            "id",
            "restaurant",
            "restaurant_name",
            "category",
            "category_name",
            "name",
            "description",
            "price",
            "discount_price",
            "effective_price",
            "preparation_time",
            "is_available",
            "ingredients",
            "calories",
            "is_popular",
            "is_recommended",
            "spicy_level",
            "stock",
            "tags",
            "rating",
            "rating_count",
            "sort_order",
            "images",
            "extras",
            "created_at",
            "updated_at",
        )
        read_only_fields = (
            "id",
            "rating",
            "rating_count",
            "created_at",
            "updated_at",
            "effective_price",
            "restaurant_name",
            "category_name",
        )


class FoodItemWriteSerializer(serializers.ModelSerializer):
    class Meta:
        model = FoodItem
        fields = (
            "restaurant",
            "category",
            "name",
            "description",
            "price",
            "discount_price",
            "preparation_time",
            "is_available",
            "ingredients",
            "calories",
            "is_popular",
            "is_recommended",
            "spicy_level",
            "stock",
            "tags",
            "sort_order",
        )

    def validate_restaurant(self, restaurant):
        request = self.context.get("request")
        user = getattr(request, "user", None)
        if user and getattr(user, "role_code", None) != "super_admin":
            if restaurant.owner_id != user.id:
                raise serializers.ValidationError("You can only manage foods for your own restaurants.")
        return restaurant


class FoodImageUploadSerializer(serializers.ModelSerializer):
    class Meta:
        model = FoodImage
        fields = ("image", "is_primary", "sort_order")


class FoodAvailabilitySerializer(serializers.Serializer):
    is_available = serializers.BooleanField()


class FoodStockSerializer(serializers.Serializer):
    stock = serializers.IntegerField(min_value=0, allow_null=True)


class FoodPriceSerializer(serializers.Serializer):
    price = serializers.DecimalField(max_digits=10, decimal_places=2, min_value=Decimal("0"))
    discount_price = serializers.DecimalField(
        max_digits=10, decimal_places=2, min_value=Decimal("0"), required=False, allow_null=True
    )

    def validate(self, attrs):
        price = attrs.get("price")
        discount = attrs.get("discount_price")
        if discount is not None and price is not None and discount > price:
            raise serializers.ValidationError(
                {"discount_price": "Discount price cannot exceed price."}
            )
        return attrs
