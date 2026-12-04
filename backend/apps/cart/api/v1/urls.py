from django.urls import path

from apps.cart.api.v1.views import (
    CartAddItemView,
    CartApplyCouponView,
    CartGiftView,
    CartRemoveCouponView,
    CartCalculateView,
    CartClearView,
    CartDetailView,
    CartItemDecreaseView,
    CartItemDeleteView,
    CartItemIncreaseView,
)

urlpatterns = [
    path("", CartDetailView.as_view(), name="cart-detail"),
    path("items/", CartAddItemView.as_view(), name="cart-add-item"),
    path("items/<uuid:item_id>/", CartItemDeleteView.as_view(), name="cart-remove-item"),
    path("items/<uuid:item_id>/increase/", CartItemIncreaseView.as_view(), name="cart-increase-item"),
    path("items/<uuid:item_id>/decrease/", CartItemDecreaseView.as_view(), name="cart-decrease-item"),
    path("apply-coupon/", CartApplyCouponView.as_view(), name="cart-apply-coupon"),
    path("remove-coupon/", CartRemoveCouponView.as_view(), name="cart-remove-coupon"),
    path("gift/", CartGiftView.as_view(), name="cart-gift"),
    path("calculate/", CartCalculateView.as_view(), name="cart-calculate"),
    path("clear/", CartClearView.as_view(), name="cart-clear"),
]
