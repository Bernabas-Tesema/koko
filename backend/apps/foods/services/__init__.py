from django.db.models import Q

from apps.foods.models import FoodItem


def get_recommended_foods(*, limit=20, restaurant_id=None):
    """
    Simple recommendation: marked recommended, or popular with strong ratings.
    """
    qs = (
        FoodItem.objects.select_related("restaurant", "category")
        .prefetch_related("images")
        .filter(is_available=True, restaurant__is_active=True)
    )
    if restaurant_id:
        qs = qs.filter(restaurant_id=restaurant_id)

    qs = qs.filter(Q(is_recommended=True) | Q(is_popular=True, rating__gte=4)).order_by(
        "-is_recommended",
        "-rating",
        "-rating_count",
        "sort_order",
        "name",
    )
    return qs[:limit]

