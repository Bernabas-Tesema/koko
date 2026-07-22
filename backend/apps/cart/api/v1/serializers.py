from rest_framework import serializers

from apps.cart.models import Cart, CartItem
from apps.foods.models import FoodItem


class CartItemSerializer(serializers.ModelSerializer):
    food_name = serializers.CharField(source="food.name", read_only=True)
    food_image = serializers.SerializerMethodField()
    line_total = serializers.DecimalField(max_digits=12, decimal_places=2, read_only=True)
    restaurant_id = serializers.UUIDField(source="food.restaurant_id", read_only=True)

    class Meta:
        model = CartItem
        fields = (
            "id",
            "food",
            "food_name",
            "food_image",
            "restaurant_id",
            "quantity",
            "unit_price",
            "customizations",
            "notes",
            "line_total",
            "created_at",
            "updated_at",
        )
        read_only_fields = ("id", "unit_price", "created_at", "updated_at", "line_total")

    def get_food_image(self, obj):
        primary = obj.food.images.filter(is_primary=True).first()
        image = primary or obj.food.images.first()
        if not image:
            return None
        request = self.context.get("request")
        url = image.image.url
        if request:
            return request.build_absolute_uri(url)
        return url


class CartSerializer(serializers.ModelSerializer):
    items = CartItemSerializer(many=True, read_only=True)
    restaurant_name = serializers.CharField(source="restaurant.name", read_only=True, default=None)
    pricing = serializers.SerializerMethodField()

    class Meta:
        model = Cart
        fields = (
            "id",
            "restaurant",
            "restaurant_name",
            "coupon_code",
            "notes",
            "items",
            "pricing",
            "created_at",
            "updated_at",
        )
        read_only_fields = fields

    def get_pricing(self, obj):
        pricing = self.context.get("pricing")
        if pricing is not None:
            return pricing
        return None


class AddCartItemSerializer(serializers.Serializer):
    food_id = serializers.UUIDField()
    quantity = serializers.IntegerField(min_value=1, default=1)
    customizations = serializers.JSONField(required=False, default=dict)
    notes = serializers.CharField(required=False, allow_blank=True, default="")

    def validate_food_id(self, value):
        try:
            food = FoodItem.objects.select_related("restaurant").get(pk=value, is_available=True)
        except FoodItem.DoesNotExist as exc:
            raise serializers.ValidationError("Food item not found or unavailable.") from exc
        if food.stock is not None and food.stock < 1:
            raise serializers.ValidationError("Food item is out of stock.")
        self.context["food"] = food
        return value


class ApplyCouponSerializer(serializers.Serializer):
    code = serializers.CharField(max_length=40)
