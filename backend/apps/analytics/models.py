from django.db import models

from apps.common.models import TimeStampedModel


class DailyMetric(TimeStampedModel):
    date = models.DateField(db_index=True)
    restaurant = models.ForeignKey(
        "restaurants.Restaurant", null=True, blank=True, on_delete=models.CASCADE, related_name="daily_metrics"
    )
    orders_count = models.PositiveIntegerField(default=0)
    completed_orders = models.PositiveIntegerField(default=0)
    cancelled_orders = models.PositiveIntegerField(default=0)
    revenue = models.DecimalField(max_digits=14, decimal_places=2, default=0)
    avg_delivery_minutes = models.FloatField(null=True, blank=True)
    new_customers = models.PositiveIntegerField(default=0)
    new_businesses = models.PositiveIntegerField(default=0)

    class Meta:
        unique_together = ("date", "restaurant")
        ordering = ["-date"]
