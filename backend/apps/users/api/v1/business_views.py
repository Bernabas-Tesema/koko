from drf_spectacular.utils import extend_schema
from rest_framework import status
from rest_framework.parsers import FormParser, JSONParser, MultiPartParser
from rest_framework.permissions import AllowAny
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsBusinessOwner
from apps.authentication.services import AuthService
from apps.common.responses import success_response
from apps.users.api.v1.serializers import (
    BusinessProfileSerializer,
    OwnerRestaurantSerializer,
    RegisterBusinessSerializer,
)
from apps.users.models import BusinessProfile


class BusinessRegisterView(APIView):
    permission_classes = [AllowAny]
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    @extend_schema(request=RegisterBusinessSerializer, tags=["Business"])
    def post(self, request):
        serializer = RegisterBusinessSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        password = data.pop("password")
        user, profile = AuthService.register_business(data=data, password=password)
        return success_response(
            {
                "id": str(user.id),
                "phone": user.phone,
                "role": user.role_code,
                "status": user.status,
                "business_profile": BusinessProfileSerializer(profile).data,
                "message": "Business registration submitted. Awaiting admin approval.",
            },
            status=status.HTTP_201_CREATED,
        )


class BusinessProfileView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsBusinessOwner]
    parser_classes = [JSONParser, MultiPartParser, FormParser]

    def _get_profile(self, user):
        try:
            return user.business_profile
        except BusinessProfile.DoesNotExist as exc:
            from rest_framework.exceptions import NotFound

            raise NotFound("Business profile not found.") from exc

    @extend_schema(responses=BusinessProfileSerializer, tags=["Business"])
    def get(self, request):
        profile = self._get_profile(request.user)
        return success_response(BusinessProfileSerializer(profile).data)

    @extend_schema(request=BusinessProfileSerializer, tags=["Business"])
    def patch(self, request):
        profile = self._get_profile(request.user)
        serializer = BusinessProfileSerializer(profile, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)


class BusinessRestaurantsView(APIView):
    """List restaurants owned by the authenticated business owner."""

    permission_classes = [IsAuthenticatedAndActive, IsBusinessOwner]

    @extend_schema(responses=OwnerRestaurantSerializer(many=True), tags=["Business"])
    def get(self, request):
        restaurants = request.user.restaurants.all().order_by("name")
        return success_response(OwnerRestaurantSerializer(restaurants, many=True).data)
