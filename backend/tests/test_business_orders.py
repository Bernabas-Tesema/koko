"""Order status transition rules — no database required."""

from decimal import Decimal

import pytest

from django.conf import settings

# Ensure Django is configured for model imports without a live DB.
if not settings.configured:
    import os

    os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.development")
    import django

    django.setup()

from apps.orders.models import Order
from apps.orders.services import OrderService


def test_business_transition_pending_to_accepted():
    assert Order.Status.ACCEPTED in OrderService.BUSINESS_TRANSITIONS[Order.Status.PENDING]
    assert Order.Status.REJECTED in OrderService.BUSINESS_TRANSITIONS[Order.Status.PENDING]
    assert Order.Status.PREPARING not in OrderService.BUSINESS_TRANSITIONS[Order.Status.PENDING]


def test_restaurant_cannot_mark_delivered_after_pickup():
    allowed = OrderService.BUSINESS_TRANSITIONS[Order.Status.PICKED_UP]
    assert Order.Status.DELIVERED not in allowed
    assert Order.Status.ON_THE_WAY in OrderService.DRIVER_TRANSITIONS[Order.Status.PICKED_UP]
    assert Order.Status.DELIVERED in OrderService.DRIVER_TRANSITIONS[Order.Status.ON_THE_WAY]


def test_reject_requires_note():
    order = Order(status=Order.Status.PENDING)
    with pytest.raises(ValueError, match="Rejection reason"):
        OrderService.assert_business_transition(order, Order.Status.REJECTED, note="")


def test_invalid_skip_to_ready():
    order = Order(status=Order.Status.PENDING)
    with pytest.raises(ValueError, match="Invalid status transition"):
        OrderService.assert_business_transition(order, Order.Status.READY)


def test_commission_math():
    rate = Decimal("0.15")
    gross = Decimal("1000")
    discounts = Decimal("100")
    after = gross - discounts
    commission = (after * rate).quantize(Decimal("0.01"))
    net = after - commission
    assert commission == Decimal("135.00")
    assert net == Decimal("765.00")
