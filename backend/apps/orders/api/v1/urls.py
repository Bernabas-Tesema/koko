from django.urls import include, path
from rest_framework.routers import DefaultRouter

from apps.orders.api.v1.views import CheckoutView, OrderViewSet

router = DefaultRouter()
router.register("", OrderViewSet, basename="order")

urlpatterns = [
    path("checkout/", CheckoutView.as_view(), name="order-checkout"),
    path("", include(router.urls)),
]
