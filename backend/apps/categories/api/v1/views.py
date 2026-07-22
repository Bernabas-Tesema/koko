from rest_framework import viewsets
from rest_framework.permissions import AllowAny, SAFE_METHODS

from apps.authentication.permissions import IsAuthenticatedAndActive, IsSuperAdmin
from apps.categories.api.v1.serializers import CategorySerializer
from apps.categories.models import Category
from apps.common.mixins import SuccessResponseMixin


class CategoryViewSet(SuccessResponseMixin, viewsets.ModelViewSet):
    serializer_class = CategorySerializer
    lookup_field = "pk"
    search_fields = ("name", "name_am", "slug")
    ordering_fields = ("sort_order", "name", "created_at")
    ordering = ("sort_order", "name")
    filterset_fields = ("is_active",)

    def get_queryset(self):
        qs = Category.objects.all()
        if self.request.method in SAFE_METHODS and not (
            self.request.user.is_authenticated
            and getattr(self.request.user, "role_code", None) == "super_admin"
        ):
            qs = qs.filter(is_active=True)
        return qs

    def get_permissions(self):
        if self.action in ("list", "retrieve"):
            return [AllowAny()]
        return [IsAuthenticatedAndActive(), IsSuperAdmin()]
