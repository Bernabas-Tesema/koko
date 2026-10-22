import re


def normalize_ethiopian_phone(phone: str) -> str:
    """Normalize to E.164 (+2519XXXXXXXX). Accepts 09…, 9…, +251…, 251…."""
    digits = re.sub(r"\D", "", (phone or "").strip())
    if digits.startswith("251") and len(digits) >= 12:
        digits = digits[3:]
    if digits.startswith("0") and len(digits) == 10:
        digits = digits[1:]
    if len(digits) == 9 and digits.startswith("9"):
        return f"+251{digits}"
    raise ValueError("Enter a valid Ethiopian phone number")


def phone_local_digits(phone: str) -> str:
    """Return 9-digit local form (9XXXXXXXX) for Flutter-style matching."""
    return normalize_ethiopian_phone(phone)[4:]
