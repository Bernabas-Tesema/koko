from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import NotFound, PermissionDenied
from rest_framework.permissions import AllowAny, SAFE_METHODS

from apps.authentication.permissions import IsAuthenticatedAndActive, IsBusinessOwner
from apps.common.mixins import SuccessResponseMixin
from apps.common.responses import success_response
from apps.foods.api.v1.filters import FoodItemFilter
from apps.foods.api.v1.serializers import (
    FoodAvailabilitySerializer,
    FoodImageSerializer,
    FoodImageUploadSerializer,
    FoodItemSerializer,
    FoodItemWriteSerializer,
    FoodPriceSerializer,
    FoodStockSerializer,
)
from apps.foods.models import FoodImage, FoodItem
from apps.foods.services import get_recommended_foods


class FoodItemViewSet(SuccessResponseMixin, viewsets.ModelViewSet):
    filterset_class = FoodItemFilter
    search_fields = ("name", "description", "ingredients")
    ordering_fields = ("price", "rating", "rating_count", "sort_order", "name", "created_at")
    ordering = ("sort_order", "name")
    lookup_field = "pk"

    def get_queryset(self):
        qs = FoodItem.objects.select_related("restaurant", "category").prefetch_related("images")
        if self.action in ("list", "retrieve", "recommended") or (
            self.request.method in SAFE_METHODS and self.action not in ("mine",)
        ):
            if self.action in ("list", "retrieve", "recommended"):
                qs = qs.filter(restaurant__is_active=True)
                # Public list defaults to available unless explicitly filtered
                if self.action == "list" and "is_available" not in self.request.query_params:
                    qs = qs.filter(is_available=True)
        return qs

    def get_serializer_class(self):
        if self.action in ("create", "update", "partial_update"):
            return FoodItemWriteSerializer
        return FoodItemSerializer

    def get_permissions(self):
        if self.action in ("list", "retrieve", "recommended"):
            return [AllowAny()]
        return [IsAuthenticatedAndActive(), IsBusinessOwner()]

    def _check_food_owner(self, food):
        user = self.request.user
        if getattr(user, "role_code", None) == "super_admin":
            return
        if food.restaurant.owner_id != user.id:
            raise PermissionDenied("You can only manage foods for your own restaurants.")

    def perform_create(self, serializer):
        serializer.save()

    def perform_update(self, serializer):
        self._check_food_owner(serializer.instance)
        serializer.save()

    def perform_destroy(self, instance):
        self._check_food_owner(instance)
        instance.delete()

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        self.perform_create(serializer)
        return success_response(FoodItemSerializer(serializer.instance).data, status=201)

    def update(self, request, *args, **kwargs):
        partial = kwargs.pop("partial", False)
        instance = self.get_object()
        self._check_food_owner(instance)
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)
        return success_response(FoodItemSerializer(serializer.instance).data)

    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        self._check_food_owner(instance)
        self.perform_destroy(instance)
        return success_response({"detail": "Food item deleted."})

    @action(detail=False, methods=["get"], url_path="recommended", permission_classes=[AllowAny])
    def recommended(self, request):
        restaurant_id = request.query_params.get("restaurant")
        try:
            limit = int(request.query_params.get("limit", 20))
        except (TypeError, ValueError):
            limit = 20
        limit = max(1, min(limit, 100))
        foods = get_recommended_foods(limit=limit, restaurant_id=restaurant_id)
        return success_response(FoodItemSerializer(foods, many=True).data)

    @action(detail=True, methods=["post"], url_path="images")
    def add_image(self, request, pk=None):
        food = self.get_object()
        self._check_food_owner(food)
        serializer = FoodImageUploadSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        if serializer.validated_data.get("is_primary"):
            food.images.update(is_primary=False)
        image = FoodImage.objects.create(food=food, **serializer.validated_data)
        return success_response(FoodImageSerializer(image).data, status=201)

    @action(
        detail=True,
        methods=["delete"],
        url_path=r"images/(?P<image_id>[^/.]+)",
    )
    def delete_image(self, request, pk=None, image_id=None):
        food = self.get_object()
        self._check_food_owner(food)
        image = food.images.filter(pk=image_id).first()
        if not image:
            raise NotFound("Image not found.")
        image.delete()
        return success_response({"detail": "Image deleted."})

    @action(detail=True, methods=["post"], url_path="availability")
    def availability(self, request, pk=None):
        food = self.get_object()
        self._check_food_owner(food)
        serializer = FoodAvailabilitySerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        food.is_available = serializer.validated_data["is_available"]
        food.save(update_fields=["is_available", "updated_at"])
        return success_response(FoodItemSerializer(food).data)

    @action(detail=True, methods=["post"], url_path="stock")
    def stock(self, request, pk=None):
        food = self.get_object()
        self._check_food_owner(food)
        serializer = FoodStockSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        food.stock = serializer.validated_data["stock"]
        food.save(update_fields=["stock", "updated_at"])
        return success_response(FoodItemSerializer(food).data)

    @action(detail=True, methods=["post"], url_path="prices")
    def prices(self, request, pk=None):
        food = self.get_object()
        self._check_food_owner(food)
        serializer = FoodPriceSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        food.price = serializer.validated_data["price"]
        if "discount_price" in serializer.validated_data:
            food.discount_price = serializer.validated_data["discount_price"]
        food.save(update_fields=["price", "discount_price", "updated_at"])
        return success_response(FoodItemSerializer(food).data)
