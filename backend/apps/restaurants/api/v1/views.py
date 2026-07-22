from rest_framework import viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import PermissionDenied, ValidationError
from rest_framework.permissions import AllowAny

from apps.authentication.permissions import IsAuthenticatedAndActive, IsBusinessOwner
from apps.cart.services import haversine_km
from apps.common.mixins import SuccessResponseMixin
from apps.common.responses import success_response
from apps.restaurants.api.v1.filters import RestaurantFilter
from apps.restaurants.api.v1.serializers import (
    DeliveryRadiusSerializer,
    RestaurantImageUploadSerializer,
    RestaurantListSerializer,
    RestaurantSerializer,
    RestaurantWriteSerializer,
    WorkingHourBulkSerializer,
    WorkingHourSerializer,
)
from apps.restaurants.models import Restaurant, WorkingHour


class RestaurantViewSet(SuccessResponseMixin, viewsets.ModelViewSet):
    filterset_class = RestaurantFilter
    search_fields = ("name", "description", "address", "city")
    ordering_fields = ("rating", "rating_count", "name", "created_at", "avg_prep_time_minutes")
    ordering = ("-is_featured", "-rating", "name")
    lookup_field = "pk"

    def get_queryset(self):
        qs = Restaurant.objects.select_related("owner", "business_profile").prefetch_related(
            "working_hours"
        )
        if self.action == "mine":
            return qs.filter(owner=self.request.user)

        if self.action in ("list", "retrieve", "search"):
            qs = qs.filter(is_active=True)
        return qs

    def get_serializer_class(self):
        if self.action in ("create", "update", "partial_update"):
            return RestaurantWriteSerializer
        if self.action in ("list", "search"):
            return RestaurantListSerializer
        return RestaurantSerializer

    def get_permissions(self):
        if self.action in ("list", "retrieve", "search"):
            return [AllowAny()]
        if self.action == "working_hours" and self.request.method == "GET":
            return [AllowAny()]
        return [IsAuthenticatedAndActive(), IsBusinessOwner()]

    def _is_owner(self, restaurant):
        user = self.request.user
        if not user or not user.is_authenticated:
            return False
        if getattr(user, "role_code", None) == "super_admin":
            return True
        return restaurant.owner_id == user.id

    def check_object_owner(self, restaurant):
        if not self._is_owner(restaurant):
            raise PermissionDenied("You do not own this restaurant.")

    def _apply_distance(self, restaurants):
        """Annotate/filter by distance when lat/lng provided. Accepts queryset or list."""
        lat = self.request.query_params.get("lat")
        lng = self.request.query_params.get("lng")
        distance = self.request.query_params.get("distance")
        if not lat or not lng:
            return restaurants

        try:
            lat_f, lng_f = float(lat), float(lng)
            max_km = float(distance) if distance not in (None, "") else None
        except (TypeError, ValueError) as exc:
            raise ValidationError({"lat": "lat, lng, and distance must be valid numbers."}) from exc

        items = list(restaurants)
        annotated = []
        for restaurant in items:
            km = round(haversine_km(restaurant.latitude, restaurant.longitude, lat_f, lng_f), 2)
            if max_km is not None and km > max_km:
                continue
            restaurant.distance_km = km
            annotated.append(restaurant)
        annotated.sort(key=lambda r: r.distance_km)
        return annotated

    def list(self, request, *args, **kwargs):
        queryset = self.filter_queryset(self.get_queryset())
        queryset = self._apply_distance(queryset)
        page = self.paginate_queryset(queryset)
        serializer = self.get_serializer(page if page is not None else queryset, many=True)
        if page is not None:
            return success_response(
                {
                    "count": self.paginator.page.paginator.count,
                    "next": self.paginator.get_next_link(),
                    "previous": self.paginator.get_previous_link(),
                    "results": serializer.data,
                }
            )
        return success_response(serializer.data)

    def perform_create(self, serializer):
        user = self.request.user
        business_profile = getattr(user, "business_profile", None)
        serializer.save(owner=user, business_profile=business_profile)

    def perform_update(self, serializer):
        self.check_object_owner(serializer.instance)
        serializer.save()

    def perform_destroy(self, instance):
        self.check_object_owner(instance)
        instance.delete()

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        self.perform_create(serializer)
        return success_response(RestaurantSerializer(serializer.instance).data, status=201)

    def update(self, request, *args, **kwargs):
        partial = kwargs.pop("partial", False)
        instance = self.get_object()
        self.check_object_owner(instance)
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)
        return success_response(RestaurantSerializer(serializer.instance).data)

    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        self.check_object_owner(instance)
        self.perform_destroy(instance)
        return success_response({"detail": "Restaurant deleted."})

    @action(detail=False, methods=["get"], url_path="mine")
    def mine(self, request):
        queryset = self.filter_queryset(self.get_queryset())
        page = self.paginate_queryset(queryset)
        serializer = RestaurantSerializer(page if page is not None else queryset, many=True)
        if page is not None:
            return success_response(
                {
                    "count": self.paginator.page.paginator.count,
                    "next": self.paginator.get_next_link(),
                    "previous": self.paginator.get_previous_link(),
                    "results": serializer.data,
                }
            )
        return success_response(serializer.data)

    @action(detail=False, methods=["get"], url_path="search", permission_classes=[AllowAny])
    def search(self, request):
        return self.list(request)

    @action(detail=True, methods=["post"], url_path="open")
    def open(self, request, pk=None):
        restaurant = self.get_object()
        self.check_object_owner(restaurant)
        restaurant.is_open = True
        restaurant.save(update_fields=["is_open", "updated_at"])
        return success_response(RestaurantSerializer(restaurant).data)

    @action(detail=True, methods=["post"], url_path="close")
    def close(self, request, pk=None):
        restaurant = self.get_object()
        self.check_object_owner(restaurant)
        restaurant.is_open = False
        restaurant.save(update_fields=["is_open", "updated_at"])
        return success_response(RestaurantSerializer(restaurant).data)

    @action(detail=True, methods=["post"], url_path="logo")
    def logo(self, request, pk=None):
        restaurant = self.get_object()
        self.check_object_owner(restaurant)
        serializer = RestaurantImageUploadSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        restaurant.logo = serializer.validated_data["image"]
        restaurant.save(update_fields=["logo", "updated_at"])
        return success_response(RestaurantSerializer(restaurant).data)

    @action(detail=True, methods=["post"], url_path="cover")
    def cover(self, request, pk=None):
        restaurant = self.get_object()
        self.check_object_owner(restaurant)
        serializer = RestaurantImageUploadSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        restaurant.cover_image = serializer.validated_data["image"]
        restaurant.save(update_fields=["cover_image", "updated_at"])
        return success_response(RestaurantSerializer(restaurant).data)

    @action(detail=True, methods=["get", "put"], url_path="working-hours")
    def working_hours(self, request, pk=None):
        restaurant = self.get_object()
        if request.method == "GET":
            data = WorkingHourSerializer(restaurant.working_hours.all(), many=True).data
            return success_response(data)

        self.check_object_owner(restaurant)
        serializer = WorkingHourBulkSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        hours = serializer.validated_data["hours"]
        restaurant.working_hours.all().delete()
        created = [
            WorkingHour.objects.create(restaurant=restaurant, **hour_data) for hour_data in hours
        ]
        return success_response(WorkingHourSerializer(created, many=True).data)

    @action(detail=True, methods=["patch", "put"], url_path="delivery-radius")
    def delivery_radius(self, request, pk=None):
        restaurant = self.get_object()
        self.check_object_owner(restaurant)
        serializer = DeliveryRadiusSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        restaurant.delivery_radius_km = serializer.validated_data["delivery_radius_km"]
        restaurant.save(update_fields=["delivery_radius_km", "updated_at"])
        return success_response(RestaurantSerializer(restaurant).data)
