from drf_spectacular.utils import extend_schema
from rest_framework import status
from rest_framework.exceptions import NotFound
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsCustomer
from apps.common.responses import success_response
from apps.users.api.v1.serializers import FavoriteFoodSerializer, FavoriteRestaurantSerializer
from apps.users.models import CustomerProfile, FavoriteFood, FavoriteRestaurant


def get_customer_profile(user):
    try:
        return user.customer_profile
    except CustomerProfile.DoesNotExist as exc:
        raise NotFound("Customer profile not found.") from exc


class FavoriteRestaurantListCreateView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    @extend_schema(responses=FavoriteRestaurantSerializer(many=True), tags=["Favorites"])
    def get(self, request):
        customer = get_customer_profile(request.user)
        qs = FavoriteRestaurant.objects.filter(customer=customer).select_related("restaurant")
        return success_response(FavoriteRestaurantSerializer(qs, many=True).data)

    @extend_schema(request=FavoriteRestaurantSerializer, tags=["Favorites"])
    def post(self, request):
        customer = get_customer_profile(request.user)
        serializer = FavoriteRestaurantSerializer(
            data=request.data,
            context={"customer": customer, "request": request},
        )
        serializer.is_valid(raise_exception=True)
        favorite = serializer.save()
        return success_response(
            FavoriteRestaurantSerializer(favorite).data,
            status=status.HTTP_201_CREATED,
        )


class FavoriteRestaurantDeleteView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    @extend_schema(tags=["Favorites"])
    def delete(self, request, restaurant_id):
        customer = get_customer_profile(request.user)
        deleted, _ = FavoriteRestaurant.objects.filter(
            customer=customer, restaurant_id=restaurant_id
        ).delete()
        if not deleted:
            raise NotFound("Favorite restaurant not found.")
        return success_response({"message": "Removed from favorites."})


class FavoriteFoodListCreateView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    @extend_schema(responses=FavoriteFoodSerializer(many=True), tags=["Favorites"])
    def get(self, request):
        customer = get_customer_profile(request.user)
        qs = FavoriteFood.objects.filter(customer=customer).select_related("food")
        return success_response(FavoriteFoodSerializer(qs, many=True).data)

    @extend_schema(request=FavoriteFoodSerializer, tags=["Favorites"])
    def post(self, request):
        customer = get_customer_profile(request.user)
        serializer = FavoriteFoodSerializer(
            data=request.data,
            context={"customer": customer, "request": request},
        )
        serializer.is_valid(raise_exception=True)
        favorite = serializer.save()
        return success_response(
            FavoriteFoodSerializer(favorite).data,
            status=status.HTTP_201_CREATED,
        )


class FavoriteFoodDeleteView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    @extend_schema(tags=["Favorites"])
    def delete(self, request, food_id):
        customer = get_customer_profile(request.user)
        deleted, _ = FavoriteFood.objects.filter(customer=customer, food_id=food_id).delete()
        if not deleted:
            raise NotFound("Favorite food not found.")
        return success_response({"message": "Removed from favorites."})
