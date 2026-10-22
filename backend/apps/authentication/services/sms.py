"""SMS delivery for OTP codes.

Production: configure SMS_PROVIDER and credentials in env.
DEBUG: codes are returned in API responses and logged — never hardcode in the Flutter UI.
"""

from __future__ import annotations

import logging

from django.conf import settings

logger = logging.getLogger(__name__)


def send_sms(phone: str, message: str) -> bool:
    """Send an SMS via the configured provider. Stub logs in DEBUG."""
    provider = getattr(settings, "SMS_PROVIDER", "console")
    if provider == "console" or settings.DEBUG:
        logger.info("SMS -> %s | %s", phone, message)
        return True

    # Hook real providers here (Africa's Talking, Twilio, etc.)
    logger.warning("SMS provider %s not implemented; message not sent to %s", provider, phone)
    return False


def send_otp_sms(phone: str, code: str) -> bool:
    return send_sms(
        phone,
        f"KOKO Delivery verification code: {code}. Valid for {settings.OTP_EXPIRY_MINUTES} minutes.",
    )
