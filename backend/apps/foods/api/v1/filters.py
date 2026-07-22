import django_filters
from django.db.models import Q

from apps.foods.models import FoodItem


class FoodItemFilter(django_filters.FilterSet):
    search = django_filters.CharFilter(method="filter_search")
    restaurant = django_filters.UUIDFilter(field_name="restaurant_id")
    category = django_filters.UUIDFilter(field_name="category_id")
    popular = django_filters.BooleanFilter(field_name="is_popular")
    recommended = django_filters.BooleanFilter(field_name="is_recommended")
    price_min = django_filters.NumberFilter(method="filter_price_min")
    price_max = django_filters.NumberFilter(method="filter_price_max")
    is_available = django_filters.BooleanFilter()

    class Meta:
        model = FoodItem
        fields = ("restaurant", "category", "is_available", "popular", "recommended")

    def filter_search(self, queryset, name, value):
        return queryset.filter(
            Q(name__icontains=value)
            | Q(description__icontains=value)
            | Q(ingredients__icontains=value)
        )

    def filter_price_min(self, queryset, name, value):
        return queryset.filter(
            Q(discount_price__gte=value) | Q(discount_price__isnull=True, price__gte=value)
        )

    def filter_price_max(self, queryset, name, value):
        return queryset.filter(
            Q(discount_price__lte=value) | Q(discount_price__isnull=True, price__lte=value)
        )
