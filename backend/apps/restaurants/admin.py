from django.contrib import admin

from apps.restaurants.models import (
    City,
    Coupon,
    DeliveryFeeRule,
    Promotion,
    Restaurant,
    WorkingHour,
)


class WorkingHourInline(admin.TabularInline):
    model = WorkingHour
    extra = 0


@admin.register(Restaurant)
class RestaurantAdmin(admin.ModelAdmin):
    list_display = (
        "name",
        "city",
        "owner",
        "is_open",
        "is_active",
        "rating",
        "created_at",
    )
    list_filter = ("city", "is_open", "is_active", "is_featured")
    search_fields = ("name", "address", "phone", "owner__phone", "owner__full_name")
    inlines = [WorkingHourInline]
    raw_id_fields = ("owner", "business_profile")


@admin.register(WorkingHour)
class WorkingHourAdmin(admin.ModelAdmin):
    list_display = ("restaurant", "weekday", "opens_at", "closes_at", "is_closed")
    list_filter = ("weekday", "is_closed")


@admin.register(Coupon)
class CouponAdmin(admin.ModelAdmin):
    list_display = (
        "code",
        "discount_type",
        "discount_value",
        "restaurant",
        "is_active",
        "starts_at",
        "ends_at",
        "used_count",
    )
    list_filter = ("discount_type", "is_active")
    search_fields = ("code",)


@admin.register(City)
class CityAdmin(admin.ModelAdmin):
    list_display = ("name", "delivery_fee", "is_active")
    search_fields = ("name", "name_am")


@admin.register(DeliveryFeeRule)
class DeliveryFeeRuleAdmin(admin.ModelAdmin):
    list_display = ("city", "min_distance_km", "max_distance_km", "fee", "is_active")
    list_filter = ("city", "is_active")


@admin.register(Promotion)
class PromotionAdmin(admin.ModelAdmin):
    list_display = ("title", "restaurant", "is_active", "starts_at", "ends_at", "sort_order")
    list_filter = ("is_active",)
    search_fields = ("title",)
