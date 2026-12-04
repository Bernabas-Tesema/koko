import logging
import secrets
from decimal import Decimal

from django.conf import settings
from django.db import transaction
from django.utils import timezone

from apps.common.i18n import t_user
from apps.orders.models import Order
from apps.payments.chapa import ChapaClient, ChapaError, clean_tx_ref
from apps.payments.models import Payment, Transaction

logger = logging.getLogger(__name__)

ONLINE_METHODS = {Payment.Method.CHAPA, Payment.Method.TELEBIRR, Payment.Method.CBE_BIRR}


class PaymentError(ValueError):
    pass


class PaymentService:
    """Payment orchestration. Chapa is the online gateway: Telebirr / CBE Birr
    selections are routed through Chapa's hosted checkout as well."""

    # ------------------------------------------------------------------ helpers
    @staticmethod
    def is_online(method: str) -> bool:
        return method in ONLINE_METHODS

    @staticmethod
    def _tx_ref(order: Order, attempt: int) -> str:
        return clean_tx_ref(f"{order.order_number}-{attempt}-{secrets.token_hex(3)}")

    @staticmethod
    def _urls(payment: Payment) -> tuple[str, str]:
        base = settings.PUBLIC_BASE_URL.rstrip("/")
        callback = f"{base}/api/v1/payments/chapa/callback/"
        return_url = f"{base}/api/v1/payments/chapa/return/{payment.order_id}/"
        return callback, return_url

    # ------------------------------------------------------------------ initiate
    @staticmethod
    def start_checkout(payment: Payment) -> Payment:
        """Create a Chapa hosted checkout for an online payment."""
        order = payment.order
        if payment.status in (Payment.Status.PAID, Payment.Status.REFUNDED):
            raise PaymentError("Payment already finalized")
        if order.status != Order.Status.AWAITING_PAYMENT:
            raise PaymentError("This order is no longer awaiting payment")

        user = order.customer.user
        names = (user.full_name or "").split(" ", 1)
        attempt = payment.attempts + 1
        tx_ref = PaymentService._tx_ref(order, attempt)
        callback_url, return_url = PaymentService._urls(payment)
        try:
            body = ChapaClient().initialize(
                tx_ref=tx_ref,
                amount=payment.amount,
                currency=payment.currency or "ETB",
                email=user.email or "",
                first_name=names[0] if names else "",
                last_name=names[1] if len(names) > 1 else "",
                phone_number=user.phone,
                callback_url=callback_url,
                return_url=return_url,
                title="KOKO Order",
                description=f"Order {order.order_number} from {order.restaurant.name}",
                meta={"order_id": str(order.id), "order_number": order.order_number},
            )
        except ChapaError as exc:
            payment.failure_reason = str(exc)[:255]
            payment.save(update_fields=["failure_reason", "updated_at"])
            raise PaymentError(str(exc)) from exc

        payment.attempts = attempt
        payment.provider_reference = tx_ref
        payment.checkout_url = body["data"]["checkout_url"]
        payment.provider_response = {"initialize": body}
        payment.status = Payment.Status.PENDING
        payment.failure_reason = ""
        payment.save()
        Transaction.objects.create(
            user=user,
            payment=payment,
            tx_type=Transaction.TxType.PAYMENT,
            amount=payment.amount,
            reference=tx_ref,
            metadata={"action": "initiate", "method": payment.method, "gateway": "chapa"},
            status="pending",
        )
        return payment

    @staticmethod
    def initiate(*, order: Order, method: str) -> Payment:
        """(Re)start payment for an order — used by the "Pay again" button."""
        if method not in Payment.Method.values:
            raise PaymentError("Unsupported payment method")
        with transaction.atomic():
            payment, _ = Payment.objects.select_for_update().get_or_create(
                order=order,
                defaults={"method": method, "amount": order.total_amount},
            )
            if payment.status in (Payment.Status.PAID, Payment.Status.REFUNDED):
                raise PaymentError("Payment already finalized")
            payment.method = method
            payment.amount = order.total_amount
            payment.save(update_fields=["method", "amount", "updated_at"])

        if method == Payment.Method.COD:
            if order.status == Order.Status.AWAITING_PAYMENT:
                from apps.orders.services import OrderService

                OrderService.confirm_order(order, note="Switched to cash on delivery")
            return payment
        return PaymentService.start_checkout(payment)

    # ------------------------------------------------------------------ verify
    @staticmethod
    def verify_and_apply(payment: Payment) -> Payment:
        """Ask Chapa for the real status of ``payment`` and apply it. Idempotent."""
        if not payment.provider_reference or payment.method == Payment.Method.COD:
            return payment
        if payment.status in (Payment.Status.PAID, Payment.Status.REFUNDED):
            return payment
        try:
            result = ChapaClient().verify(payment.provider_reference)
        except ChapaError as exc:
            logger.info("Chapa verify pending for %s: %s", payment.provider_reference, exc)
            return payment

        if result.is_success:
            if result.amount is not None and result.amount < payment.amount:
                logger.error(
                    "Chapa amount mismatch for %s: got %s expected %s",
                    payment.provider_reference,
                    result.amount,
                    payment.amount,
                )
                return PaymentService.mark_failed(payment, reason="Amount mismatch")
            return PaymentService.mark_paid(
                payment,
                provider_response={"verify": result.raw},
                gateway_reference=result.reference,
            )
        if result.status == "failed":
            return PaymentService.mark_failed(payment, reason="Declined by payment provider")
        return payment

    @staticmethod
    def mark_paid(payment: Payment, *, provider_response=None, gateway_reference=""):
        from apps.orders.services import OrderService

        with transaction.atomic():
            payment = Payment.objects.select_for_update().select_related("order").get(pk=payment.pk)
            if payment.status == Payment.Status.PAID:
                return payment
            payment.status = Payment.Status.PAID
            payment.paid_at = timezone.now()
            payment.receipt_number = payment.receipt_number or f"RCPT-{secrets.token_hex(4).upper()}"
            payment.failure_reason = ""
            response = dict(payment.provider_response or {})
            if provider_response:
                response.update(provider_response)
            if gateway_reference:
                response["gateway_reference"] = gateway_reference
            payment.provider_response = response
            payment.save()
            Transaction.objects.create(
                user=payment.order.customer.user,
                payment=payment,
                tx_type=Transaction.TxType.PAYMENT,
                amount=payment.amount,
                reference=gateway_reference or payment.provider_reference,
                metadata={"action": "paid", "method": payment.method},
                status="completed",
            )
            order = payment.order

        if order.status == Order.Status.AWAITING_PAYMENT:
            OrderService.confirm_order(order, note="Payment received")
        elif order.status in (Order.Status.CANCELLED, Order.Status.REJECTED):
            # Paid after the order expired → give the money back automatically.
            PaymentService.refund(payment, reason="Payment received after order was cancelled")
        return payment

    @staticmethod
    def mark_failed(payment: Payment, *, reason=""):
        from apps.notifications.services import NotificationService

        if payment.status != Payment.Status.PENDING:
            return payment
        payment.status = Payment.Status.FAILED
        payment.failure_reason = (reason or "")[:255]
        payment.save(update_fields=["status", "failure_reason", "updated_at"])
        order = payment.order
        NotificationService.notify_key(
            order.customer.user,
            "payment.failed",
            data={"order_id": str(order.id), "type": "payment_failed"},
            order_number=order.order_number,
        )
        return payment

    # ------------------------------------------------------------------ refunds
    @staticmethod
    def refund(payment: Payment, *, amount: Decimal | None = None, reason: str = "") -> Payment:
        """Refund a paid payment (Chapa refund API). COD payments are never refunded here."""
        from apps.authentication.services.sms import send_sms
        from apps.notifications.services import NotificationService

        if payment.status != Payment.Status.PAID or payment.method == Payment.Method.COD:
            return payment
        refund_amount = amount if amount is not None else payment.amount
        try:
            body = ChapaClient().refund(payment.provider_reference, amount=refund_amount, reason=reason)
        except ChapaError as exc:
            logger.error("Chapa refund failed for %s: %s", payment.provider_reference, exc)
            payment.failure_reason = f"Refund failed: {exc}"[:255]
            payment.save(update_fields=["failure_reason", "updated_at"])
            return payment

        payment.status = Payment.Status.REFUNDED
        payment.refund_amount = refund_amount
        payment.refunded_at = timezone.now()
        payment.refund_reference = str((body.get("data") or {}).get("refund_reference") or "")[:120]
        payment.provider_response = {**(payment.provider_response or {}), "refund": body}
        payment.save()
        order = payment.order
        user = order.customer.user
        Transaction.objects.create(
            user=user,
            payment=payment,
            tx_type=Transaction.TxType.REFUND,
            amount=refund_amount,
            reference=payment.refund_reference or payment.provider_reference,
            metadata={"reason": reason},
            status="completed",
        )
        params = {"order_number": order.order_number, "amount": f"{refund_amount:.2f}"}
        NotificationService.notify_key(
            user, "order.refunded", data={"order_id": str(order.id), "type": "refund"}, **params
        )
        send_sms(user.phone, t_user(user, "sms.order_refunded", **params))
        return payment
