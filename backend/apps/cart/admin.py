from django.contrib import admin

from apps.cart.models import Cart, CartItem


class CartItemInline(admin.TabularInline):
    model = CartItem
    extra = 0
    raw_id_fields = ("food",)


@admin.register(Cart)
class CartAdmin(admin.ModelAdmin):
    list_display = ("customer", "restaurant", "coupon_code", "created_at", "updated_at")
    search_fields = ("customer__user__phone", "customer__user__full_name", "coupon_code")
    raw_id_fields = ("customer", "restaurant")
    inlines = [CartItemInline]


@admin.register(CartItem)
class CartItemAdmin(admin.ModelAdmin):
    list_display = ("cart", "food", "quantity", "unit_price", "created_at")
    raw_id_fields = ("cart", "food")
