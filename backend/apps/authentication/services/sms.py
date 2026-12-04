"""SMS delivery (OTP codes, order numbers, delivery PINs).

Providers
---------
* ``console``      – log only (default; used automatically when DEBUG=True)
* ``afromessage``  – AfroMessage (Ethiopian SMS gateway): set AFROMESSAGE_TOKEN,
                     AFROMESSAGE_SENDER and/or AFROMESSAGE_IDENTIFIER_ID.
"""

from __future__ import annotations

import logging

import requests
from django.conf import settings

logger = logging.getLogger(__name__)


def _send_afromessage(phone: str, message: str) -> bool:
    token = getattr(settings, "AFROMESSAGE_TOKEN", "")
    if not token:
        logger.warning("AFROMESSAGE_TOKEN missing; SMS to %s not sent", phone)
        return False
    params = {"to": phone, "message": message}
    if settings.AFROMESSAGE_IDENTIFIER_ID:
        params["from"] = settings.AFROMESSAGE_IDENTIFIER_ID
    if settings.AFROMESSAGE_SENDER:
        params["sender"] = settings.AFROMESSAGE_SENDER
    try:
        resp = requests.post(
            f"{settings.AFROMESSAGE_BASE_URL.rstrip('/')}/send",
            headers={"Authorization": f"Bearer {token}"},
            json=params,
            timeout=15,
        )
        ok = resp.ok and (resp.json() or {}).get("acknowledge") == "success"
        if not ok:
            logger.warning("AfroMessage rejected SMS to %s: %s", phone, resp.text[:300])
        return ok
    except (requests.RequestException, ValueError) as exc:
        logger.warning("AfroMessage error for %s: %s", phone, exc)
        return False


def send_sms(phone: str, message: str) -> bool:
    """Send an SMS via the configured provider. Never raises."""
    if not phone:
        return False
    provider = getattr(settings, "SMS_PROVIDER", "console")
    if provider == "console" or settings.DEBUG:
        logger.info("SMS -> %s | %s", phone, message)
        return True
    if provider == "afromessage":
        return _send_afromessage(phone, message)
    logger.warning("SMS provider %s not implemented; message not sent to %s", provider, phone)
    return False


def send_otp_sms(phone: str, code: str) -> bool:
    return send_sms(
        phone,
        f"KOKO Delivery verification code: {code}. Valid for {settings.OTP_EXPIRY_MINUTES} minutes.",
    )
