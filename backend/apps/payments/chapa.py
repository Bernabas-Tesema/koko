"""Chapa payment gateway client.

Docs: https://developer.chapa.co

Flow used by KOKO
-----------------
1. ``initialize``  POST {base}/transaction/initialize  → hosted ``checkout_url``
2. Customer pays on Chapa's hosted page (Telebirr, CBE Birr, M-Pesa, cards, ...).
3. Chapa calls our ``callback_url`` (GET) and sends a webhook (POST).
4. We **always** confirm with ``verify``  GET {base}/transaction/verify/<tx_ref>
   before marking anything paid — callbacks and webhooks are only treated as hints.
5. ``refund``      POST {base}/refund/<tx_ref> for cancelled/rejected paid orders.

When no ``CHAPA_SECRET_KEY`` is configured and ``DEBUG`` is on, :class:`ChapaClient`
switches to a local simulator so the whole flow can be exercised offline.
"""

from __future__ import annotations

import hashlib
import hmac
import logging
import re
from dataclasses import dataclass
from decimal import Decimal

import requests
from django.conf import settings

logger = logging.getLogger(__name__)


class ChapaError(Exception):
    pass


@dataclass
class ChapaVerification:
    tx_ref: str
    status: str  # "success" | "failed" | "pending"
    amount: Decimal | None
    currency: str
    reference: str
    raw: dict

    @property
    def is_success(self) -> bool:
        return self.status == "success"


_TX_REF_RE = re.compile(r"[^A-Za-z0-9\-_.]")


def clean_tx_ref(value: str) -> str:
    """Chapa tx_ref must be unique and use letters, digits, - _ . only."""
    return _TX_REF_RE.sub("", value)[:50]


def normalize_et_phone(phone: str) -> str:
    """Chapa expects Ethiopian numbers as 09XXXXXXXX or 07XXXXXXXX."""
    digits = re.sub(r"\D", "", phone or "")
    if digits.startswith("251") and len(digits) == 12:
        digits = "0" + digits[3:]
    elif len(digits) == 9 and digits[0] in "79":
        digits = "0" + digits
    return digits if re.fullmatch(r"0[79]\d{8}", digits) else ""


class ChapaClient:
    def __init__(self, secret_key: str | None = None, base_url: str | None = None):
        self.secret_key = secret_key if secret_key is not None else settings.CHAPA_SECRET_KEY
        self.base_url = (base_url or settings.CHAPA_BASE_URL).rstrip("/")
        self.timeout = settings.CHAPA_TIMEOUT_SECONDS

    # ------------------------------------------------------------------ helpers
    @property
    def simulated(self) -> bool:
        return not self.secret_key and settings.DEBUG

    @property
    def is_test_mode(self) -> bool:
        return self.simulated or self.secret_key.startswith("CHASECK_TEST")

    def _headers(self) -> dict:
        return {"Authorization": f"Bearer {self.secret_key}", "Content-Type": "application/json"}

    def _request(self, method: str, path: str, **kwargs) -> dict:
        if not self.secret_key:
            raise ChapaError("CHAPA_SECRET_KEY is not configured")
        url = f"{self.base_url}/{path.lstrip('/')}"
        try:
            resp = requests.request(method, url, headers=self._headers(), timeout=self.timeout, **kwargs)
        except requests.RequestException as exc:
            logger.warning("Chapa %s %s failed: %s", method, path, exc)
            raise ChapaError("Could not reach Chapa. Please try again.") from exc
        try:
            body = resp.json()
        except ValueError:
            body = {"message": resp.text[:300]}
        if resp.status_code >= 400 or body.get("status") == "failed":
            message = body.get("message")
            if isinstance(message, dict):  # field validation errors
                message = "; ".join(f"{k}: {v}" for k, v in message.items())
            logger.warning("Chapa %s %s -> %s %s", method, path, resp.status_code, body)
            raise ChapaError(message or f"Chapa error ({resp.status_code})")
        return body

    # ------------------------------------------------------------------ API
    def initialize(
        self,
        *,
        tx_ref: str,
        amount: Decimal,
        currency: str = "ETB",
        email: str = "",
        first_name: str = "",
        last_name: str = "",
        phone_number: str = "",
        callback_url: str = "",
        return_url: str = "",
        title: str = "KOKO Order",
        description: str = "",
        meta: dict | None = None,
    ) -> dict:
        payload = {
            "amount": str(Decimal(amount).quantize(Decimal("0.01"))),
            "currency": currency,
            "tx_ref": clean_tx_ref(tx_ref),
            "callback_url": callback_url,
            "return_url": return_url,
            "first_name": first_name[:50] or "KOKO",
            "last_name": last_name[:50] or "Customer",
            # Chapa: title max 16 chars, description letters/numbers/-_. and spaces.
            "customization[title]": title[:16],
            "customization[description]": re.sub(r"[^A-Za-z0-9\-_. ]", "", description)[:120],
        }
        if email:
            payload["email"] = email
        phone = normalize_et_phone(phone_number)
        if phone:
            payload["phone_number"] = phone
        if meta:
            payload["meta"] = meta

        if self.simulated:
            checkout = f"{settings.PUBLIC_BASE_URL.rstrip('/')}/api/v1/payments/chapa/simulate/{payload['tx_ref']}/"
            return {"status": "success", "message": "Hosted Link (simulated)", "data": {"checkout_url": checkout}}

        body = self._request("POST", "/transaction/initialize", json=payload)
        checkout_url = (body.get("data") or {}).get("checkout_url")
        if not checkout_url:
            raise ChapaError("Chapa did not return a checkout URL")
        return body

    def verify(self, tx_ref: str) -> ChapaVerification:
        if self.simulated:
            from apps.payments.models import Payment

            payment = Payment.objects.filter(provider_reference=tx_ref).first()
            simulated_status = (payment.provider_response or {}).get("simulated_status") if payment else None
            status = simulated_status or "pending"
            return ChapaVerification(
                tx_ref=tx_ref,
                status=status,
                amount=payment.amount if payment else None,
                currency="ETB",
                reference=f"SIM-{tx_ref[-8:]}",
                raw={"simulated": True, "status": status},
            )

        body = self._request("GET", f"/transaction/verify/{clean_tx_ref(tx_ref)}")
        data = body.get("data") or {}
        amount = data.get("amount")
        return ChapaVerification(
            tx_ref=data.get("tx_ref") or tx_ref,
            status=(data.get("status") or "pending").lower(),
            amount=Decimal(str(amount)) if amount not in (None, "") else None,
            currency=data.get("currency") or "ETB",
            reference=data.get("reference") or "",
            raw=body,
        )

    def refund(self, tx_ref: str, *, amount: Decimal | None = None, reason: str = "") -> dict:
        if self.simulated:
            return {"status": "success", "message": "Refund simulated", "data": {"tx_ref": tx_ref}}
        payload = {"reason": reason[:200] or "Order cancelled"}
        if amount is not None:
            payload["amount"] = str(Decimal(amount).quantize(Decimal("0.01")))
        return self._request("POST", f"/refund/{clean_tx_ref(tx_ref)}", json=payload)


def verify_webhook_signature(raw_body: bytes, headers) -> bool:
    """Validate a Chapa webhook.

    Chapa signs webhooks with the *secret hash* configured in the dashboard:
    ``x-chapa-signature`` = HMAC-SHA256(secret_hash, raw request body) and
    ``Chapa-Signature``   = HMAC-SHA256(secret_hash, secret_hash).
    Either matching is accepted. If no secret is configured the webhook is only
    accepted in DEBUG (the payment is still re-verified with the API).
    """
    secret = settings.CHAPA_WEBHOOK_SECRET
    if not secret:
        return bool(settings.DEBUG)
    key = secret.encode()
    expected_body = hmac.new(key, raw_body, hashlib.sha256).hexdigest()
    expected_secret = hmac.new(key, key, hashlib.sha256).hexdigest()
    candidates = [
        headers.get("x-chapa-signature") or headers.get("X-Chapa-Signature") or "",
        headers.get("chapa-signature") or headers.get("Chapa-Signature") or "",
    ]
    return any(
        sig and (hmac.compare_digest(sig, expected_body) or hmac.compare_digest(sig, expected_secret))
        for sig in candidates
    )
