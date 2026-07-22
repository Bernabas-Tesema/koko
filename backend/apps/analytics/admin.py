from django.contrib import admin

from apps.analytics.models import DailyMetric


@admin.register(DailyMetric)
class DailyMetricAdmin(admin.ModelAdmin):
    list_display = (
        "date",
        "restaurant",
        "orders_count",
        "completed_orders",
        "cancelled_orders",
        "revenue",
        "avg_delivery_minutes",
    )
    list_filter = ("date",)
    raw_id_fields = ("restaurant",)
    date_hierarchy = "date"
