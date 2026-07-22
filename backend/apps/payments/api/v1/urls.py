from django.urls import path

from apps.payments.api.v1.views import (
    PaymentInitiateView,
    PaymentReceiptView,
    PaymentStatusView,
    TransactionListView,
)

urlpatterns = [
    path("initiate/", PaymentInitiateView.as_view(), name="payment-initiate"),
    path("status/<uuid:payment_id>/", PaymentStatusView.as_view(), name="payment-status"),
    path("transactions/", TransactionListView.as_view(), name="payment-transactions"),
    path("receipt/<uuid:payment_id>/", PaymentReceiptView.as_view(), name="payment-receipt"),
]
