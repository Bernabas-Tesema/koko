from drf_spectacular.utils import extend_schema, extend_schema_view
from rest_framework import status, viewsets
from rest_framework.parsers import FormParser, JSONParser, MultiPartParser
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsCustomer
from apps.common.responses import success_response
from apps.users.api.v1.serializers import (
    CustomerAddressSerializer,
    CustomerProfileSerializer,
    ProfilePhotoSerializer,
)
from apps.users.models import CustomerAddress, CustomerProfile


def get_customer_profile(user):
    profile, _ = CustomerProfile.objects.get_or_create(user=user)
    return profile


class CustomerProfileView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]
    parser_classes = [JSONParser, MultiPartParser, FormParser]

    @extend_schema(responses=CustomerProfileSerializer, tags=["Customers"])
    def get(self, request):
        profile = get_customer_profile(request.user)
        return success_response(CustomerProfileSerializer(profile).data)

    @extend_schema(request=CustomerProfileSerializer, tags=["Customers"])
    def patch(self, request):
        profile = get_customer_profile(request.user)
        serializer = CustomerProfileSerializer(profile, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)


class CustomerProfilePhotoView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]
    parser_classes = [MultiPartParser, FormParser]

    @extend_schema(request=ProfilePhotoSerializer, tags=["Customers"])
    def post(self, request):
        serializer = ProfilePhotoSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = request.user
        user.profile_photo = serializer.validated_data["profile_photo"]
        user.save(update_fields=["profile_photo", "updated_at"])
        return success_response(
            {
                "profile_photo": user.profile_photo.url if user.profile_photo else None,
            }
        )


@extend_schema_view(
    list=extend_schema(tags=["Customers"]),
    retrieve=extend_schema(tags=["Customers"]),
    create=extend_schema(tags=["Customers"]),
    update=extend_schema(tags=["Customers"]),
    partial_update=extend_schema(tags=["Customers"]),
    destroy=extend_schema(tags=["Customers"]),
)
class CustomerAddressViewSet(viewsets.ModelViewSet):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]
    serializer_class = CustomerAddressSerializer
    http_method_names = ["get", "post", "put", "patch", "delete", "head", "options"]

    def get_queryset(self):
        return CustomerAddress.objects.filter(customer__user=self.request.user).order_by(
            "-is_default", "-created_at"
        )

    def get_serializer_context(self):
        ctx = super().get_serializer_context()
        ctx["customer"] = get_customer_profile(self.request.user)
        return ctx

    def list(self, request, *args, **kwargs):
        queryset = self.filter_queryset(self.get_queryset())
        serializer = self.get_serializer(queryset, many=True)
        return success_response(serializer.data)

    def retrieve(self, request, *args, **kwargs):
        instance = self.get_object()
        return success_response(self.get_serializer(instance).data)

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data, status=status.HTTP_201_CREATED)

    def update(self, request, *args, **kwargs):
        partial = kwargs.pop("partial", False)
        instance = self.get_object()
        serializer = self.get_serializer(instance, data=request.data, partial=partial)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)

    def destroy(self, request, *args, **kwargs):
        instance = self.get_object()
        instance.delete()
        return success_response({"message": "Address deleted."}, status=status.HTTP_200_OK)
