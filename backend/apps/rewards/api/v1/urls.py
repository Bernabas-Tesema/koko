from django.urls import path

from apps.rewards.api.v1 import views

urlpatterns = [
    path("gifts/", views.MyGiftsView.as_view(), name="my-gifts"),
    path("offers/", views.OffersView.as_view(), name="offers"),
]

admin_urlpatterns = [
    path("gifts/", views.AdminGiftListCreateView.as_view(), name="admin-gifts"),
    path("gifts/<uuid:gift_id>/", views.AdminGiftDetailView.as_view(), name="admin-gift-detail"),
    path("gifts/<uuid:gift_id>/grant/", views.AdminGiftGrantView.as_view(), name="admin-gift-grant"),
    path("customer-gifts/", views.AdminCustomerGiftListView.as_view(), name="admin-customer-gifts"),
    path("customer-gifts/<uuid:cg_id>/revoke/", views.AdminCustomerGiftRevokeView.as_view(), name="admin-customer-gift-revoke"),
]
