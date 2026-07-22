from django.urls import path

from apps.users.api.v1.favorite_views import (
    FavoriteFoodDeleteView,
    FavoriteFoodListCreateView,
    FavoriteRestaurantDeleteView,
    FavoriteRestaurantListCreateView,
)

urlpatterns = [
    path(
        "restaurants/",
        FavoriteRestaurantListCreateView.as_view(),
        name="favorite-restaurants",
    ),
    path(
        "restaurants/<uuid:restaurant_id>/",
        FavoriteRestaurantDeleteView.as_view(),
        name="favorite-restaurant-delete",
    ),
    path(
        "foods/",
        FavoriteFoodListCreateView.as_view(),
        name="favorite-foods",
    ),
    path(
        "foods/<uuid:food_id>/",
        FavoriteFoodDeleteView.as_view(),
        name="favorite-food-delete",
    ),
]
