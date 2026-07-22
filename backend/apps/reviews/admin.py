from django.contrib import admin

from apps.reviews.models import DriverReview, FoodReview, RestaurantReview


@admin.register(RestaurantReview)
class RestaurantReviewAdmin(admin.ModelAdmin):
    list_display = ("restaurant", "customer", "rating", "created_at")
    list_filter = ("rating",)
    search_fields = ("restaurant__name", "customer__user__phone", "comment")
    raw_id_fields = ("order", "restaurant", "customer")


@admin.register(FoodReview)
class FoodReviewAdmin(admin.ModelAdmin):
    list_display = ("food", "customer", "rating", "created_at")
    list_filter = ("rating",)
    search_fields = ("food__name", "customer__user__phone", "comment")
    raw_id_fields = ("order", "food", "customer")


@admin.register(DriverReview)
class DriverReviewAdmin(admin.ModelAdmin):
    list_display = ("driver", "customer", "rating", "created_at")
    list_filter = ("rating",)
    search_fields = ("driver__user__phone", "customer__user__phone", "comment")
    raw_id_fields = ("order", "driver", "customer")
