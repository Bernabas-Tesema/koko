"""Chapa gateway endpoints: callback, webhook, return page, verify + DEBUG simulator."""

import json
import logging

from django.conf import settings
from django.http import HttpResponse, HttpResponseNotFound
from django.utils.html import escape
from django.views.decorators.csrf import csrf_exempt
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive
from apps.common.responses import success_response
from apps.orders.models import Order
from apps.payments.api.v1.serializers import PaymentSerializer
from apps.payments.chapa import verify_webhook_signature
from apps.payments.models import Payment
from apps.payments.services import PaymentService

logger = logging.getLogger(__name__)


def _payment_by_ref(tx_ref: str):
    if not tx_ref:
        return None
    return Payment.objects.select_related("order__customer__user").filter(provider_reference=tx_ref).first()


class ChapaCallbackView(APIView):
    """GET from Chapa after a checkout: ?trx_ref=<tx_ref>&ref_id=<chapa ref>&status=success"""

    permission_classes = [AllowAny]
    authentication_classes = []

    def get(self, request):
        tx_ref = request.query_params.get("trx_ref") or request.query_params.get("tx_ref") or ""
        payment = _payment_by_ref(tx_ref)
        if not payment:
            return success_response({"detail": "Unknown transaction"}, status=status.HTTP_404_NOT_FOUND)
        payment = PaymentService.verify_and_apply(payment)  # never trust the query string
        return success_response({"status": payment.status, "order_number": payment.order.order_number})


@csrf_exempt
def chapa_webhook(request):
    """POST webhook from Chapa. Signature-checked, then re-verified with the API."""
    if request.method != "POST":
        return HttpResponse(status=405)
    raw = request.body or b""
    if not verify_webhook_signature(raw, request.headers):
        logger.warning("Rejected Chapa webhook with invalid signature")
        return HttpResponse(status=401)
    try:
        payload = json.loads(raw.decode() or "{}")
    except ValueError:
        return HttpResponse(status=400)
    tx_ref = payload.get("tx_ref") or payload.get("trx_ref") or (payload.get("data") or {}).get("tx_ref")
    payment = _payment_by_ref(tx_ref)
    if payment:
        PaymentService.verify_and_apply(payment)
    # Always 200 so Chapa does not retry forever for unknown refs.
    return HttpResponse(status=200)


class PaymentVerifyView(APIView):
    """The app calls this when the customer comes back from the hosted checkout."""

    permission_classes = [IsAuthenticatedAndActive]

    def post(self, request, order_id):
        payment = Payment.objects.select_related("order__customer__user").filter(order_id=order_id).first()
        if not payment:
            return success_response({"detail": "Payment not found"}, status=status.HTTP_404_NOT_FOUND)
        if request.user.role_code != "super_admin" and payment.order.customer.user_id != request.user.id:
            return success_response({"detail": "Forbidden"}, status=status.HTTP_403_FORBIDDEN)
        payment = PaymentService.verify_and_apply(payment)
        payment.order.refresh_from_db()
        data = PaymentSerializer(payment).data
        data["order_status"] = payment.order.status
        return success_response(data)


_PAGE = """<!doctype html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>KOKO</title>
<style>body{{margin:0;font-family:-apple-system,Segoe UI,Roboto,sans-serif;background:#0F0F10;color:#fff;
display:flex;min-height:100vh;align-items:center;justify-content:center}}.c{{max-width:380px;padding:32px;
text-align:center}}.i{{width:72px;height:72px;border-radius:50%;display:flex;align-items:center;justify-content:center;
margin:0 auto 20px;font-size:36px;background:{color}}}h1{{font-size:22px;margin:0 0 8px}}p{{color:#B5B5BA;line-height:1.5}}
a,button{{display:block;margin-top:20px;padding:15px;border-radius:14px;background:#06C167;color:#000;font-weight:700;
text-decoration:none;border:0;width:100%;font-size:16px;cursor:pointer}}button.s{{background:#2A2A2E;color:#fff}}</style>
</head><body><div class="c"><div class="i">{icon}</div><h1>{title}</h1><p>{body}</p>{actions}</div></body></html>"""


def chapa_return(request, order_id):
    """Page Chapa redirects the customer's browser to. Bounces back into the app."""
    payment = Payment.objects.select_related("order").filter(order_id=order_id).first()
    if not payment:
        return HttpResponseNotFound("Order not found")
    payment = PaymentService.verify_and_apply(payment)
    order = payment.order
    link = f"{settings.APP_PAYMENT_DEEP_LINK}?order_id={order.id}&status={payment.status}"
    if payment.status == Payment.Status.PAID:
        ctx = dict(color="#06C167", icon="✓", title="Payment successful · ክፍያ ተሳክቷል",
                   body=f"Order <b>{escape(order.order_number)}</b> is confirmed. We sent the order number by SMS.")
    elif payment.status == Payment.Status.FAILED:
        ctx = dict(color="#E5484D", icon="!", title="Payment failed · ክፍያ አልተሳካም",
                   body="Your payment did not go through. Return to KOKO to try again.")
    else:
        ctx = dict(color="#F5A524", icon="…", title="Confirming payment · ክፍያ እየተረጋገጠ ነው",
                   body="This usually takes a few seconds. You can return to the app.")
    ctx["actions"] = f'<a href="{escape(link)}">Back to KOKO · ወደ ኮኮ ይመለሱ</a>'
    return HttpResponse(_PAGE.format(**ctx))


@csrf_exempt
def chapa_simulator(request, tx_ref):
    """DEBUG-only stand-in for Chapa's hosted checkout (used when no secret key is set)."""
    if not settings.DEBUG or settings.CHAPA_SECRET_KEY:
        return HttpResponseNotFound()
    payment = _payment_by_ref(tx_ref)
    if not payment:
        return HttpResponseNotFound("Unknown transaction")
    if request.method == "POST":
        outcome = "success" if request.POST.get("outcome") == "success" else "failed"
        payment.provider_response = {**(payment.provider_response or {}), "simulated_status": outcome}
        payment.save(update_fields=["provider_response", "updated_at"])
        PaymentService.verify_and_apply(payment)
        from django.shortcuts import redirect

        return redirect(f"/api/v1/payments/chapa/return/{payment.order_id}/")
    ctx = dict(
        color="#7B61FF",
        icon="₿",
        title=f"Chapa test checkout · {payment.amount} ETB",
        body=f"Order {escape(payment.order.order_number)}. This simulator only exists in DEBUG without a Chapa key.",
        actions=(
            '<form method="post"><button name="outcome" value="success">Pay now (success)</button>'
            '<button class="s" name="outcome" value="failed">Decline (failure)</button></form>'
        ),
    )
    return HttpResponse(_PAGE.format(**ctx))


class PaymentRetryView(APIView):
    """Create a fresh checkout for an order still awaiting payment."""

    permission_classes = [IsAuthenticatedAndActive]

    def post(self, request, order_id):
        order = Order.objects.select_related("customer__user").filter(id=order_id).first()
        if not order or order.customer.user_id != request.user.id:
            return success_response({"detail": "Order not found"}, status=status.HTTP_404_NOT_FOUND)
        method = request.data.get("method") or getattr(getattr(order, "payment", None), "method", "chapa")
        try:
            payment = PaymentService.initiate(order=order, method=method)
        except ValueError as exc:
            return success_response({"detail": str(exc)}, status=status.HTTP_400_BAD_REQUEST)
        return success_response(PaymentSerializer(payment).data)
