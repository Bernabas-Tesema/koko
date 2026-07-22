from django.urls import path

from apps.analytics.api.v1.views import (
    OverviewAnalyticsView,
    SalesAnalyticsView,
    TopDriversView,
    TopFoodsView,
    TopRestaurantsView,
)

urlpatterns = [
    path("sales/daily/", SalesAnalyticsView.as_view(), {"period": "daily"}, name="analytics-sales-daily"),
    path("sales/weekly/", SalesAnalyticsView.as_view(), {"period": "weekly"}, name="analytics-sales-weekly"),
    path("sales/monthly/", SalesAnalyticsView.as_view(), {"period": "monthly"}, name="analytics-sales-monthly"),
    path("top/restaurants/", TopRestaurantsView.as_view(), name="analytics-top-restaurants"),
    path("top/foods/", TopFoodsView.as_view(), name="analytics-top-foods"),
    path("top/drivers/", TopDriversView.as_view(), name="analytics-top-drivers"),
    path("overview/", OverviewAnalyticsView.as_view(), name="analytics-overview"),
]
