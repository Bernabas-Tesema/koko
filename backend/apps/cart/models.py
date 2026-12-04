from django.db import models

from apps.common.models import SoftDeleteModel, TimeStampedModel


class Cart(SoftDeleteModel):
    customer = models.OneToOneField(
        "users.CustomerProfile", on_delete=models.CASCADE, related_name="cart"
    )
    restaurant = models.ForeignKey(
        "restaurants.Restaurant",
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name="carts",
    )
    coupon_code = models.CharField(max_length=40, blank=True)
    gift = models.ForeignKey(
        "rewards.CustomerGift", null=True, blank=True, on_delete=models.SET_NULL, related_name="+"
    )
    notes = models.TextField(blank=True)

    def __str__(self):
        return f"Cart<{self.customer_id}>"


class CartItem(TimeStampedModel):
    cart = models.ForeignKey(Cart, on_delete=models.CASCADE, related_name="items")
    food = models.ForeignKey("foods.FoodItem", on_delete=models.CASCADE)
    quantity = models.PositiveIntegerField(default=1)
    unit_price = models.DecimalField(max_digits=10, decimal_places=2)
    customizations = models.JSONField(default=dict, blank=True)
    notes = models.CharField(max_length=255, blank=True)


    @property
    def line_total(self):
        return self.unit_price * self.quantity
