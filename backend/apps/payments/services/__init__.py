import secrets

from django.db import transaction
from django.utils import timezone

from apps.orders.models import Order
from apps.payments.models import Payment, Transaction


class PaymentProviderStub:
    """Stub integrations for local/dev payment providers."""

    @staticmethod
    def initiate(payment: Payment) -> dict:
        reference = f"{payment.method.upper()}-{secrets.token_hex(8)}"
        response = {
            "provider": payment.method,
            "reference": reference,
            "checkout_url": f"https://pay.stub.local/{payment.method}/{reference}",
            "status": "pending",
        }
        if payment.method == Payment.Method.COD:
            response["checkout_url"] = None
            response["message"] = "Pay cash on delivery"
        return response


class PaymentService:
    @staticmethod
    @transaction.atomic
    def initiate(*, order: Order, method: str) -> Payment:
        if method not in Payment.Method.values:
            raise ValueError("Unsupported payment method")
        payment, _ = Payment.objects.select_for_update().get_or_create(
            order=order,
            defaults={
                "method": method,
                "amount": order.total_amount,
                "status": Payment.Status.PENDING,
            },
        )
        payment.method = method
        payment.amount = order.total_amount
        if payment.status in (Payment.Status.PAID, Payment.Status.REFUNDED):
            raise ValueError("Payment already finalized")
        payment.status = Payment.Status.PENDING
        provider_response = PaymentProviderStub.initiate(payment)
        payment.provider_reference = provider_response.get("reference", "")
        payment.provider_response = provider_response
        payment.save()
        Transaction.objects.create(
            user=order.customer.user,
            payment=payment,
            tx_type=Transaction.TxType.PAYMENT,
            amount=payment.amount,
            reference=payment.provider_reference,
            metadata={"action": "initiate", "method": method},
            status="pending",
        )
        return payment

    @staticmethod
    @transaction.atomic
    def mark_paid(payment: Payment, *, provider_response=None):
        payment.status = Payment.Status.PAID
        payment.paid_at = timezone.now()
        payment.receipt_number = payment.receipt_number or f"RCPT-{secrets.token_hex(4).upper()}"
        if provider_response:
            payment.provider_response = {**(payment.provider_response or {}), **provider_response}
        payment.save()
        Transaction.objects.create(
            user=payment.order.customer.user,
            payment=payment,
            tx_type=Transaction.TxType.PAYMENT,
            amount=payment.amount,
            reference=payment.provider_reference,
            metadata={"action": "paid"},
            status="completed",
        )
        return payment

