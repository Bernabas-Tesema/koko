from django.urls import path

from apps.drivers.api.v1.views import (
    AssignDriverView,
    DriverAcceptOrderView,
    DriverAvailabilityView,
    DriverClaimOrderView,
    DriverCurrentOrderView,
    DriverGPSView,
    DriverHistoryView,
    DriverMeView,
    DriverNotificationsView,
    DriverOffersView,
    DriverRatingsView,
    DriverRegisterView,
    DriverRejectOrderView,
    DriverUpdateOrderStatusView,
    DriverWalletView,
    DriverWithdrawView,
)

urlpatterns = [
    path("register/", DriverRegisterView.as_view(), name="driver-register"),
    path("me/", DriverMeView.as_view(), name="driver-me"),
    path("offers/", DriverOffersView.as_view(), name="driver-offers"),
    path("claim/<uuid:order_id>/", DriverClaimOrderView.as_view(), name="driver-claim"),
    path("accept/<uuid:order_id>/", DriverAcceptOrderView.as_view(), name="driver-accept"),
    path("reject/<uuid:order_id>/", DriverRejectOrderView.as_view(), name="driver-reject"),
    path("orders/<uuid:order_id>/status/", DriverUpdateOrderStatusView.as_view(), name="driver-order-status"),
    path("current/", DriverCurrentOrderView.as_view(), name="driver-current"),
    path("history/", DriverHistoryView.as_view(), name="driver-history"),
    path("gps/", DriverGPSView.as_view(), name="driver-gps"),
    path("availability/", DriverAvailabilityView.as_view(), name="driver-availability"),
    path("wallet/", DriverWalletView.as_view(), name="driver-wallet"),
    path("wallet/withdraw/", DriverWithdrawView.as_view(), name="driver-withdraw"),
    path("notifications/", DriverNotificationsView.as_view(), name="driver-notifications"),
    path("ratings/", DriverRatingsView.as_view(), name="driver-ratings"),
    path("assign/<uuid:order_id>/", AssignDriverView.as_view(), name="driver-assign"),
]
