from django.contrib import admin

from apps.orders.models import Order, OrderGPSPoint, OrderItem, OrderStatusHistory


class OrderItemInline(admin.TabularInline):
    model = OrderItem
    extra = 0
    readonly_fields = ("food", "food_name", "unit_price", "quantity", "line_total")


class OrderStatusHistoryInline(admin.TabularInline):
    model = OrderStatusHistory
    extra = 0
    readonly_fields = ("status", "note", "changed_by", "created_at")


@admin.register(Order)
class OrderAdmin(admin.ModelAdmin):
    list_display = (
        "order_number",
        "customer",
        "restaurant",
        "status",
        "total_amount",
        "created_at",
    )
    list_filter = ("status", "created_at")
    search_fields = ("order_number", "customer__user__phone", "restaurant__name")
    raw_id_fields = ("customer", "restaurant", "driver")
    inlines = [OrderItemInline, OrderStatusHistoryInline]


@admin.register(OrderItem)
class OrderItemAdmin(admin.ModelAdmin):
    list_display = ("order", "food_name", "quantity", "unit_price", "line_total")
    search_fields = ("food_name", "order__order_number")


@admin.register(OrderStatusHistory)
class OrderStatusHistoryAdmin(admin.ModelAdmin):
    list_display = ("order", "status", "changed_by", "created_at")
    list_filter = ("status",)


@admin.register(OrderGPSPoint)
class OrderGPSPointAdmin(admin.ModelAdmin):
    list_display = ("order", "driver", "latitude", "longitude", "recorded_at")
    raw_id_fields = ("order", "driver")
