from django.urls import include, path
from rest_framework.routers import DefaultRouter

from apps.foods.api.v1.views import FoodItemViewSet

router = DefaultRouter()
router.register("", FoodItemViewSet, basename="food")

urlpatterns = [
    path("", include(router.urls)),
]
