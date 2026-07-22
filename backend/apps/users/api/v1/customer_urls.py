from django.urls import include, path
from rest_framework.routers import DefaultRouter

from apps.users.api.v1.customer_views import (
    CustomerAddressViewSet,
    CustomerProfilePhotoView,
    CustomerProfileView,
)

router = DefaultRouter()
router.register(r"addresses", CustomerAddressViewSet, basename="customer-address")

urlpatterns = [
    path("profile/", CustomerProfileView.as_view(), name="customer-profile"),
    path("profile/photo/", CustomerProfilePhotoView.as_view(), name="customer-profile-photo"),
    path("", include(router.urls)),
]
