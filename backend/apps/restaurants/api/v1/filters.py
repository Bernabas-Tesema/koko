import django_filters
from django.db.models import Exists, OuterRef, Q

from apps.foods.models import FoodItem
from apps.restaurants.models import Restaurant


class RestaurantFilter(django_filters.FilterSet):
    search = django_filters.CharFilter(method="filter_search")
    city = django_filters.CharFilter(lookup_expr="iexact")
    is_open = django_filters.BooleanFilter()
    rating = django_filters.NumberFilter(field_name="rating", lookup_expr="gte")
    category = django_filters.UUIDFilter(method="filter_category")
    price_min = django_filters.NumberFilter(method="filter_price_min")
    price_max = django_filters.NumberFilter(method="filter_price_max")
    popular = django_filters.BooleanFilter(method="filter_popular")

    class Meta:
        model = Restaurant
        fields = ("city", "is_open", "rating", "is_featured")

    def filter_search(self, queryset, name, value):
        return queryset.filter(
            Q(name__icontains=value)
            | Q(description__icontains=value)
            | Q(address__icontains=value)
        )

    def filter_category(self, queryset, name, value):
        foods = FoodItem.objects.filter(
            restaurant_id=OuterRef("pk"),
            category_id=value,
            is_available=True,
        )
        return queryset.filter(Exists(foods))

    def filter_price_min(self, queryset, name, value):
        foods = FoodItem.objects.filter(
            restaurant_id=OuterRef("pk"),
            is_available=True,
        ).filter(Q(discount_price__gte=value) | Q(discount_price__isnull=True, price__gte=value))
        return queryset.filter(Exists(foods))

    def filter_price_max(self, queryset, name, value):
        foods = FoodItem.objects.filter(
            restaurant_id=OuterRef("pk"),
            is_available=True,
        ).filter(Q(discount_price__lte=value) | Q(discount_price__isnull=True, price__lte=value))
        return queryset.filter(Exists(foods))

    def filter_popular(self, queryset, name, value):
        if value:
            return queryset.filter(Q(is_featured=True) | Q(rating__gte=4, rating_count__gte=5))
        return queryset
