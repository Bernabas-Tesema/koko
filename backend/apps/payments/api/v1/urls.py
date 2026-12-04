from django.urls import path

from apps.payments.api.v1.views import (
    PaymentInitiateView,
    PaymentReceiptView,
    PaymentStatusView,
    TransactionListView,
)

from apps.payments.api.v1.chapa_views import (
    ChapaCallbackView,
    PaymentRetryView,
    PaymentVerifyView,
    chapa_return,
    chapa_simulator,
    chapa_webhook,
)

urlpatterns = [
    path("chapa/callback/", ChapaCallbackView.as_view(), name="chapa-callback"),
    path("chapa/webhook/", chapa_webhook, name="chapa-webhook"),
    path("chapa/return/<uuid:order_id>/", chapa_return, name="chapa-return"),
    path("chapa/simulate/<str:tx_ref>/", chapa_simulator, name="chapa-simulate"),
    path("orders/<uuid:order_id>/verify/", PaymentVerifyView.as_view(), name="payment-verify"),
    path("orders/<uuid:order_id>/retry/", PaymentRetryView.as_view(), name="payment-retry"),
    path("initiate/", PaymentInitiateView.as_view(), name="payment-initiate"),
    path("status/<uuid:payment_id>/", PaymentStatusView.as_view(), name="payment-status"),
    path("transactions/", TransactionListView.as_view(), name="payment-transactions"),
    path("receipt/<uuid:payment_id>/", PaymentReceiptView.as_view(), name="payment-receipt"),
]
