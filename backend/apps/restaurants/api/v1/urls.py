from django.urls import include, path
from rest_framework.routers import DefaultRouter

from apps.restaurants.api.v1.views import RestaurantViewSet

router = DefaultRouter()
router.register("", RestaurantViewSet, basename="restaurant")

urlpatterns = [
    path("", include(router.urls)),
]
