from django.urls import path

from apps.reviews.api.v1.views import (
    DriverReviewCreateView,
    FoodReviewCreateView,
    FoodReviewsListView,
    RestaurantReviewCreateView,
    RestaurantReviewsListView,
)

urlpatterns = [
    path("restaurant/", RestaurantReviewCreateView.as_view(), name="review-restaurant-create"),
    path("food/", FoodReviewCreateView.as_view(), name="review-food-create"),
    path("driver/", DriverReviewCreateView.as_view(), name="review-driver-create"),
    path("restaurant/<uuid:restaurant_id>/", RestaurantReviewsListView.as_view(), name="review-restaurant-list"),
    path("food/<uuid:food_id>/", FoodReviewsListView.as_view(), name="review-food-list"),
]
