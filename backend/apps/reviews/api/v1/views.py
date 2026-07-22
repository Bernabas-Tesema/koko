from django.db import transaction
from django.db.models import Avg, Count
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsCustomer
from apps.common.responses import success_response
from apps.drivers.models import DriverProfile
from apps.foods.models import FoodItem
from apps.orders.models import Order
from apps.restaurants.models import Restaurant
from apps.reviews.api.v1.serializers import (
    DriverReviewCreateSerializer,
    DriverReviewSerializer,
    FoodReviewSerializer,
    RestaurantReviewSerializer,
)
from apps.reviews.models import DriverReview, FoodReview, RestaurantReview


def _customer_profile(user):
    return getattr(user, "customer_profile", None)


def _delivered_order(customer, order_id):
    return (
        Order.objects.filter(
            id=order_id,
            customer=customer,
            status=Order.Status.DELIVERED,
        )
        .select_related("restaurant", "driver")
        .first()
    )


class RestaurantReviewCreateView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    @transaction.atomic
    def post(self, request):
        customer = _customer_profile(request.user)
        if not customer:
            return success_response({"detail": "Customer profile required"}, status=status.HTTP_400_BAD_REQUEST)
        serializer = RestaurantReviewSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        order = _delivered_order(customer, serializer.validated_data["order"].id)
        if not order:
            return success_response({"detail": "Delivered order required"}, status=status.HTTP_400_BAD_REQUEST)
        if hasattr(order, "restaurant_review"):
            return success_response({"detail": "Already reviewed"}, status=status.HTTP_400_BAD_REQUEST)
        review = RestaurantReview.objects.create(
            order=order,
            restaurant=order.restaurant,
            customer=customer,
            rating=serializer.validated_data["rating"],
            comment=serializer.validated_data.get("comment", ""),
        )
        agg = order.restaurant.reviews.aggregate(avg=Avg("rating"), cnt=Count("id"))
        Restaurant.objects.filter(id=order.restaurant_id).update(
            rating=agg["avg"] or 0,
            rating_count=agg["cnt"] or 0,
        )
        return success_response(RestaurantReviewSerializer(review).data, status=status.HTTP_201_CREATED)


class FoodReviewCreateView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    @transaction.atomic
    def post(self, request):
        customer = _customer_profile(request.user)
        if not customer:
            return success_response({"detail": "Customer profile required"}, status=status.HTTP_400_BAD_REQUEST)
        serializer = FoodReviewSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        order = _delivered_order(customer, serializer.validated_data["order"].id)
        if not order:
            return success_response({"detail": "Delivered order required"}, status=status.HTTP_400_BAD_REQUEST)
        food = serializer.validated_data["food"]
        if not order.items.filter(food=food).exists():
            return success_response({"detail": "Food not in order"}, status=status.HTTP_400_BAD_REQUEST)
        if FoodReview.objects.filter(order=order, food=food).exists():
            return success_response({"detail": "Already reviewed"}, status=status.HTTP_400_BAD_REQUEST)
        review = FoodReview.objects.create(
            order=order,
            food=food,
            customer=customer,
            rating=serializer.validated_data["rating"],
            comment=serializer.validated_data.get("comment", ""),
        )
        agg = food.reviews.aggregate(avg=Avg("rating"), cnt=Count("id"))
        FoodItem.objects.filter(id=food.id).update(rating=agg["avg"] or 0, rating_count=agg["cnt"] or 0)
        return success_response(FoodReviewSerializer(review).data, status=status.HTTP_201_CREATED)


class DriverReviewCreateView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    @transaction.atomic
    def post(self, request):
        customer = _customer_profile(request.user)
        if not customer:
            return success_response({"detail": "Customer profile required"}, status=status.HTTP_400_BAD_REQUEST)
        serializer = DriverReviewCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        order = _delivered_order(customer, serializer.validated_data["order"].id)
        if not order or not order.driver_id:
            return success_response(
                {"detail": "Delivered order with driver required"},
                status=status.HTTP_400_BAD_REQUEST,
            )
        if hasattr(order, "driver_review"):
            return success_response({"detail": "Already reviewed"}, status=status.HTTP_400_BAD_REQUEST)
        review = DriverReview.objects.create(
            order=order,
            driver=order.driver,
            customer=customer,
            rating=serializer.validated_data["rating"],
            comment=serializer.validated_data.get("comment", ""),
        )
        agg = order.driver.reviews.aggregate(avg=Avg("rating"), cnt=Count("id"))
        DriverProfile.objects.filter(id=order.driver_id).update(
            rating=agg["avg"] or 0,
            rating_count=agg["cnt"] or 0,
        )
        return success_response(DriverReviewSerializer(review).data, status=status.HTTP_201_CREATED)


class RestaurantReviewsListView(APIView):
    permission_classes = [AllowAny]

    def get(self, request, restaurant_id):
        qs = (
            RestaurantReview.objects.filter(restaurant_id=restaurant_id)
            .select_related("customer__user")
            .order_by("-created_at")
        )
        return success_response(RestaurantReviewSerializer(qs[:100], many=True).data)


class FoodReviewsListView(APIView):
    permission_classes = [AllowAny]

    def get(self, request, food_id):
        qs = (
            FoodReview.objects.filter(food_id=food_id)
            .select_related("customer__user", "food")
            .order_by("-created_at")
        )
        return success_response(FoodReviewSerializer(qs[:100], many=True).data)
