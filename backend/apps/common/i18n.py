"""Tiny bilingual (English / Amharic) message catalog for push notifications and SMS.

Each user has ``User.language`` ("en" or "am"). Server-generated texts that reach a
person (notifications, SMS) are rendered in that language via :func:`t`.
"""

from __future__ import annotations

SUPPORTED_LANGUAGES = ("en", "am")

MESSAGES: dict[str, dict[str, str]] = {
    # ---- Customer order lifecycle -------------------------------------------------
    "order.confirmed.title": {"en": "Order confirmed", "am": "ትዕዛዝዎ ተረጋግጧል"},
    "order.confirmed.body": {
        "en": "Order {order_number} confirmed. Total {total} ETB.",
        "am": "ትዕዛዝ {order_number} ተረጋግጧል። ጠቅላላ {total} ብር።",
    },
    "order.accepted.title": {"en": "Order accepted", "am": "ትዕዛዝ ተቀባይነት አግኝቷል"},
    "order.accepted.body": {
        "en": "{restaurant} accepted order {order_number}.",
        "am": "{restaurant} ትዕዛዝ {order_number}ን ተቀብሏል።",
    },
    "order.preparing.title": {"en": "Preparing your food", "am": "ምግብዎ እየተዘጋጀ ነው"},
    "order.preparing.body": {
        "en": "Order {order_number} is being prepared.",
        "am": "ትዕዛዝ {order_number} እየተዘጋጀ ነው።",
    },
    "order.ready.title": {"en": "Order ready", "am": "ትዕዛዙ ዝግጁ ነው"},
    "order.ready.body": {
        "en": "Order {order_number} is ready and waiting for a driver.",
        "am": "ትዕዛዝ {order_number} ዝግጁ ሆኖ አሽከርካሪ እየጠበቀ ነው።",
    },
    "order.driver_accepted.title": {"en": "Driver assigned", "am": "አሽከርካሪ ተመድቧል"},
    "order.driver_accepted.body": {
        "en": "{driver} is heading to pick up order {order_number}.",
        "am": "{driver} ትዕዛዝ {order_number}ን ለመውሰድ እየሄደ ነው።",
    },
    "order.picked_up.title": {"en": "Order picked up", "am": "ትዕዛዙ ተወስዷል"},
    "order.picked_up.body": {
        "en": "Order {order_number} is on its way to you.",
        "am": "ትዕዛዝ {order_number} ወደ እርስዎ እየመጣ ነው።",
    },
    "order.on_the_way.title": {"en": "On the way", "am": "በመንገድ ላይ"},
    "order.on_the_way.body": {
        "en": "Your driver is on the way with order {order_number}.",
        "am": "አሽከርካሪዎ ትዕዛዝ {order_number}ን ይዞ በመንገድ ላይ ነው።",
    },
    "order.arrived_at_customer.title": {"en": "Driver has arrived", "am": "አሽከርካሪው ደርሷል"},
    "order.arrived_at_customer.body": {
        "en": "Your driver is outside. Share PIN {pin} to receive order {order_number}.",
        "am": "አሽከርካሪዎ ደርሷል። ትዕዛዝ {order_number}ን ለመቀበል ፒን {pin} ይስጡ።",
    },
    "order.delivered.title": {"en": "Delivered — enjoy!", "am": "ደርሷል — መልካም ምግብ!"},
    "order.delivered.body": {
        "en": "Order {order_number} was delivered. Rate your experience.",
        "am": "ትዕዛዝ {order_number} ደርሷል። እባክዎ ደረጃ ይስጡ።",
    },
    "order.cancelled.title": {"en": "Order cancelled", "am": "ትዕዛዝ ተሰርዟል"},
    "order.cancelled.body": {
        "en": "Order {order_number} was cancelled. {reason}",
        "am": "ትዕዛዝ {order_number} ተሰርዟል። {reason}",
    },
    "order.rejected.title": {"en": "Order declined", "am": "ትዕዛዝ ውድቅ ሆኗል"},
    "order.rejected.body": {
        "en": "{restaurant} could not take order {order_number}. {reason}",
        "am": "{restaurant} ትዕዛዝ {order_number}ን መቀበል አልቻለም። {reason}",
    },
    "order.refunded.title": {"en": "Refund issued", "am": "ገንዘብዎ ተመልሷል"},
    "order.refunded.body": {
        "en": "{amount} ETB for order {order_number} is being refunded to your account.",
        "am": "ለትዕዛዝ {order_number} {amount} ብር ወደ ሂሳብዎ እየተመለሰ ነው።",
    },
    "payment.failed.title": {"en": "Payment failed", "am": "ክፍያ አልተሳካም"},
    "payment.failed.body": {
        "en": "Payment for order {order_number} did not go through. Please try again.",
        "am": "ለትዕዛዝ {order_number} የተደረገው ክፍያ አልተሳካም። እባክዎ እንደገና ይሞክሩ።",
    },
    "payment.expired.body": {
        "en": "Order {order_number} was cancelled because payment was not completed in time.",
        "am": "ክፍያ በጊዜው ስላልተፈጸመ ትዕዛዝ {order_number} ተሰርዟል።",
    },
    "order.auto_cancelled.reason": {
        "en": "The restaurant did not respond in time.",
        "am": "ምግብ ቤቱ በጊዜው ምላሽ አልሰጠም።",
    },
    # ---- Restaurant ----------------------------------------------------------------
    "business.new_order.title": {"en": "New order!", "am": "አዲስ ትዕዛዝ!"},
    "business.new_order.body": {
        "en": "Order {order_number} · {items} item(s) · {total} ETB. Accept within {minutes} min.",
        "am": "ትዕዛዝ {order_number} · {items} እቃ · {total} ብር። በ{minutes} ደቂቃ ውስጥ ይቀበሉ።",
    },
    "business.driver_assigned.title": {"en": "Driver on the way", "am": "አሽከርካሪ እየመጣ ነው"},
    "business.driver_assigned.body": {
        "en": "{driver} accepted order {order_number}.",
        "am": "{driver} ትዕዛዝ {order_number}ን ተቀብሏል።",
    },
    "business.order_cancelled.title": {"en": "Order cancelled", "am": "ትዕዛዝ ተሰርዟል"},
    "business.order_cancelled.body": {
        "en": "Order {order_number} was cancelled. {reason}",
        "am": "ትዕዛዝ {order_number} ተሰርዟል። {reason}",
    },
    "business.payout.body": {
        "en": "{amount} ETB from order {order_number} was added to your wallet.",
        "am": "ከትዕዛዝ {order_number} {amount} ብር ወደ ቦርሳዎ ገብቷል።",
    },
    # ---- Driver --------------------------------------------------------------------
    "driver.new_offer.title": {"en": "New delivery nearby", "am": "በአቅራቢያ አዲስ ማድረስ"},
    "driver.new_offer.body": {
        "en": "{restaurant} → {address}. Earn {fee} ETB.",
        "am": "{restaurant} → {address}። {fee} ብር ያግኙ።",
    },
    "driver.cancelled.title": {"en": "Delivery cancelled", "am": "ማድረስ ተሰርዟል"},
    "driver.cancelled.body": {
        "en": "Delivery {order_number} was cancelled.",
        "am": "ማድረስ {order_number} ተሰርዟል።",
    },
    "driver.earning.title": {"en": "Earning added", "am": "ገቢ ተጨምሯል"},
    "driver.earning.body": {
        "en": "+{amount} ETB for delivery {order_number}.",
        "am": "ለማድረስ {order_number} +{amount} ብር።",
    },
    # ---- SMS -----------------------------------------------------------------------
    "gift.received.title": {"en": "You got a gift! 🎁", "am": "ስጦታ ደርሶዎታል! 🎁"},
    "gift.received.body": {
        "en": "{title}. Use it at checkout before {expires}.",
        "am": "{title}። ከ{expires} በፊት በክፍያ ጊዜ ይጠቀሙበት።",
    },
    "sms.gift_received": {
        "en": "KOKO: You received a gift - {title}. Open the app and pick it at checkout before {expires}.",
        "am": "KOKO: ስጦታ ደርሶዎታል - {title}። ከ{expires} በፊት መተግበሪያውን ከፍተው በክፍያ ጊዜ ይምረጡት።",
    },
    "sms.order_confirmed": {
        "en": "KOKO: Order {order_number} confirmed at {restaurant}. Total {total} ETB ({method}). "
        "Delivery PIN: {pin}. Track it in the KOKO app.",
        "am": "ኮኮ: ትዕዛዝ {order_number} በ{restaurant} ተረጋግጧል። ጠቅላላ {total} ብር ({method})። "
        "የማድረሻ ፒን: {pin}። በኮኮ መተግበሪያ ይከታተሉ።",
    },
    "sms.order_on_the_way": {
        "en": "KOKO: Order {order_number} is on the way with {driver} ({driver_phone}). PIN: {pin}",
        "am": "ኮኮ: ትዕዛዝ {order_number} ከ{driver} ({driver_phone}) ጋር በመንገድ ላይ ነው። ፒን: {pin}",
    },
    "sms.order_cancelled": {
        "en": "KOKO: Order {order_number} was cancelled. {reason}",
        "am": "ኮኮ: ትዕዛዝ {order_number} ተሰርዟል። {reason}",
    },
    "sms.order_refunded": {
        "en": "KOKO: {amount} ETB refund for order {order_number} has been initiated.",
        "am": "ኮኮ: ለትዕዛዝ {order_number} የ{amount} ብር ተመላሽ ተጀምሯል።",
    },
    "sms.business_new_order": {
        "en": "KOKO: New order {order_number} ({total} ETB). Open the KOKO app to accept.",
        "am": "ኮኮ: አዲስ ትዕዛዝ {order_number} ({total} ብር)። ለመቀበል የኮኮ መተግበሪያን ይክፈቱ።",
    },
    # ---- Payment method labels -----------------------------------------------------
    "method.cod": {"en": "Cash on delivery", "am": "በር ላይ ክፍያ"},
    "method.chapa": {"en": "Paid with Chapa", "am": "በቻፓ የተከፈለ"},
    "method.telebirr": {"en": "Telebirr", "am": "ቴሌብር"},
    "method.cbe_birr": {"en": "CBE Birr", "am": "ሲቢኢ ብር"},
}


class _SafeDict(dict):
    def __missing__(self, key):  # leave unknown placeholders untouched
        return "{" + key + "}"


def normalize_language(lang: str | None) -> str:
    lang = (lang or "en").lower()[:2]
    return lang if lang in SUPPORTED_LANGUAGES else "en"


def t(key: str, lang: str | None = "en", **params) -> str:
    """Translate ``key`` into ``lang`` and format ``params`` into it."""
    entry = MESSAGES.get(key)
    if entry is None:
        return key
    text = entry.get(normalize_language(lang)) or entry.get("en") or key
    return text.format_map(_SafeDict(**params)).strip()


def t_user(user, key: str, **params) -> str:
    return t(key, getattr(user, "language", "en"), **params)
