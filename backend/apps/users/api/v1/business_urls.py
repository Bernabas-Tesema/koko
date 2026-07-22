from django.urls import path

from apps.users.api.v1.business_views import (
    BusinessProfileView,
    BusinessRegisterView,
    BusinessRestaurantsView,
)

urlpatterns = [
    path("register/", BusinessRegisterView.as_view(), name="business-register"),
    path("profile/", BusinessProfileView.as_view(), name="business-profile"),
    path("restaurants/", BusinessRestaurantsView.as_view(), name="business-restaurants"),
]
