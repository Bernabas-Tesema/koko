from rest_framework import serializers

from apps.reviews.models import DriverReview, FoodReview, RestaurantReview


class RestaurantReviewSerializer(serializers.ModelSerializer):
    customer_name = serializers.CharField(source="customer.user.full_name", read_only=True)

    class Meta:
        model = RestaurantReview
        fields = ("id", "order", "restaurant", "rating", "comment", "customer_name", "created_at")
        read_only_fields = ("id", "restaurant", "customer_name", "created_at")


class FoodReviewSerializer(serializers.ModelSerializer):
    customer_name = serializers.CharField(source="customer.user.full_name", read_only=True)
    food_name = serializers.CharField(source="food.name", read_only=True)

    class Meta:
        model = FoodReview
        fields = ("id", "order", "food", "food_name", "rating", "comment", "customer_name", "created_at")
        read_only_fields = ("id", "food_name", "customer_name", "created_at")


class DriverReviewCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = DriverReview
        fields = ("order", "rating", "comment")


class DriverReviewSerializer(serializers.ModelSerializer):
    customer_name = serializers.CharField(source="customer.user.full_name", read_only=True)

    class Meta:
        model = DriverReview
        fields = ("id", "order", "driver", "rating", "comment", "customer_name", "created_at")
