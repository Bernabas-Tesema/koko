from django.contrib import admin

from apps.foods.models import FoodExtra, FoodImage, FoodItem


class FoodImageInline(admin.TabularInline):
    model = FoodImage
    extra = 0


class FoodExtraInline(admin.TabularInline):
    model = FoodExtra
    extra = 0


@admin.register(FoodItem)
class FoodItemAdmin(admin.ModelAdmin):
    list_display = (
        "name",
        "restaurant",
        "category",
        "price",
        "discount_price",
        "is_available",
        "is_popular",
        "is_recommended",
        "stock",
        "rating",
    )
    list_filter = ("is_available", "is_popular", "is_recommended", "category")
    search_fields = ("name", "restaurant__name", "tags")
    inlines = [FoodImageInline, FoodExtraInline]
    raw_id_fields = ("restaurant", "category")


@admin.register(FoodImage)
class FoodImageAdmin(admin.ModelAdmin):
    list_display = ("food", "is_primary", "sort_order", "created_at")
    list_filter = ("is_primary",)
