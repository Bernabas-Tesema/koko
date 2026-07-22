from django.db.models import Avg, Count, Q

from apps.foods.models import FoodItem
from apps.orders.models import OrderItem
from apps.restaurants.models import Restaurant


class RecommendationEngine:
    """Simple popularity + rating based recommendations for Arba Minch."""

    @staticmethod
    def recommended_foods(*, city="Arba Minch", limit=20):
        popular_ids = (
            OrderItem.objects.filter(
                order__status="delivered",
                order__restaurant__city__iexact=city,
            )
            .values("food_id")
            .annotate(c=Count("id"))
            .order_by("-c")[:limit]
        )
        ordered_ids = [row["food_id"] for row in popular_ids]
        qs = FoodItem.objects.filter(
            Q(id__in=ordered_ids) | Q(is_recommended=True) | Q(is_popular=True),
            is_available=True,
            restaurant__city__iexact=city,
            restaurant__is_active=True,
        ).distinct()
        return qs.order_by("-is_recommended", "-is_popular", "-rating")[:limit]

    @staticmethod
    def recommended_restaurants(*, city="Arba Minch", limit=20):
        return (
            Restaurant.objects.filter(city__iexact=city, is_active=True)
            .annotate(avg_rating=Avg("rating"), order_count=Count("orders"))
            .order_by("-is_featured", "-avg_rating", "-order_count")[:limit]
        )
