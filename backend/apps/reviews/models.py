from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models

from apps.common.models import SoftDeleteModel


class RestaurantReview(SoftDeleteModel):
    order = models.OneToOneField("orders.Order", on_delete=models.CASCADE, related_name="restaurant_review")
    restaurant = models.ForeignKey("restaurants.Restaurant", on_delete=models.CASCADE, related_name="reviews")
    customer = models.ForeignKey("users.CustomerProfile", on_delete=models.CASCADE, related_name="restaurant_reviews")
    rating = models.PositiveSmallIntegerField(validators=[MinValueValidator(1), MaxValueValidator(5)])
    comment = models.TextField(blank=True)

    class Meta:
        ordering = ["-created_at"]


class FoodReview(SoftDeleteModel):
    order = models.ForeignKey("orders.Order", on_delete=models.CASCADE, related_name="food_reviews")
    food = models.ForeignKey("foods.FoodItem", on_delete=models.CASCADE, related_name="reviews")
    customer = models.ForeignKey("users.CustomerProfile", on_delete=models.CASCADE, related_name="food_reviews")
    rating = models.PositiveSmallIntegerField(validators=[MinValueValidator(1), MaxValueValidator(5)])
    comment = models.TextField(blank=True)

    class Meta:
        unique_together = ("order", "food")
        ordering = ["-created_at"]


class DriverReview(SoftDeleteModel):
    order = models.OneToOneField("orders.Order", on_delete=models.CASCADE, related_name="driver_review")
    driver = models.ForeignKey("drivers.DriverProfile", on_delete=models.CASCADE, related_name="reviews")
    customer = models.ForeignKey("users.CustomerProfile", on_delete=models.CASCADE, related_name="driver_reviews")
    rating = models.PositiveSmallIntegerField(validators=[MinValueValidator(1), MaxValueValidator(5)])
    comment = models.TextField(blank=True)

    class Meta:
        ordering = ["-created_at"]
