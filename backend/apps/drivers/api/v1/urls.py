from django.urls import path

from apps.drivers.api.v1.views import (
    AssignDriverView,
    DriverAcceptOrderView,
    DriverAvailabilityView,
    DriverCurrentOrderView,
    DriverGPSView,
    DriverHistoryView,
    DriverMeView,
    DriverNotificationsView,
    DriverRatingsView,
    DriverRegisterView,
    DriverRejectOrderView,
    DriverWalletView,
    DriverWithdrawView,
)

urlpatterns = [
    path("register/", DriverRegisterView.as_view(), name="driver-register"),
    path("me/", DriverMeView.as_view(), name="driver-me"),
    path("accept/<uuid:order_id>/", DriverAcceptOrderView.as_view(), name="driver-accept"),
    path("reject/<uuid:order_id>/", DriverRejectOrderView.as_view(), name="driver-reject"),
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
