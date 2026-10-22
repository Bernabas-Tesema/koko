from django.core.validators import MaxValueValidator, MinValueValidator
from django.db import models

from apps.common.models import SoftDeleteModel, TimeStampedModel


class FoodItem(SoftDeleteModel):
    restaurant = models.ForeignKey(
        "restaurants.Restaurant", on_delete=models.CASCADE, related_name="foods"
    )
    category = models.ForeignKey(
        "categories.Category", on_delete=models.PROTECT, related_name="foods"
    )
    name = models.CharField(max_length=200)
    description = models.TextField(blank=True)
    price = models.DecimalField(max_digits=10, decimal_places=2)
    discount_price = models.DecimalField(max_digits=10, decimal_places=2, null=True, blank=True)
    preparation_time = models.PositiveIntegerField(default=15, help_text="Minutes")
    is_available = models.BooleanField(default=True)
    ingredients = models.TextField(blank=True)
    calories = models.PositiveIntegerField(null=True, blank=True)
    is_popular = models.BooleanField(default=False)
    is_recommended = models.BooleanField(default=False)
    spicy_level = models.PositiveSmallIntegerField(
        default=0, validators=[MinValueValidator(0), MaxValueValidator(5)]
    )
    stock = models.PositiveIntegerField(null=True, blank=True)
    tags = models.JSONField(default=list, blank=True)
    rating = models.DecimalField(max_digits=3, decimal_places=2, default=0)
    rating_count = models.PositiveIntegerField(default=0)
    sort_order = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ["sort_order", "name"]
        indexes = [
            models.Index(fields=["restaurant", "is_available"]),
            models.Index(fields=["name"]),
            models.Index(fields=["is_popular", "is_recommended"]),
        ]

    def __str__(self):
        return self.name

    @property
    def effective_price(self):
        return self.discount_price if self.discount_price is not None else self.price


class FoodImage(TimeStampedModel):
    food = models.ForeignKey(FoodItem, on_delete=models.CASCADE, related_name="images")
    image = models.ImageField(upload_to="foods/images/")
    is_primary = models.BooleanField(default=False)
    sort_order = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ["sort_order", "created_at"]


class FoodExtra(TimeStampedModel):
    """Optional paid extras / customizations for a food item."""

    food = models.ForeignKey(FoodItem, on_delete=models.CASCADE, related_name="extras")
    name = models.CharField(max_length=120)
    price = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    is_available = models.BooleanField(default=True)
    sort_order = models.PositiveIntegerField(default=0)

    class Meta:
        ordering = ["sort_order", "name"]

    def __str__(self):
        return f"{self.name} (+{self.price})"
