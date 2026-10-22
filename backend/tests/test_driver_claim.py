"""Driver assignment claim + status transition rules (no live DB required)."""

from django.conf import settings

if not settings.configured:
    import os

    os.environ.setdefault("DJANGO_SETTINGS_MODULE", "config.settings.development")
    import django

    django.setup()

from apps.orders.models import Order
from apps.orders.services import OrderService


def test_driver_cannot_skip_to_delivered_from_assigned():
    allowed = OrderService.DRIVER_TRANSITIONS[Order.Status.DRIVER_ASSIGNED]
    assert Order.Status.DELIVERED not in allowed
    assert Order.Status.DRIVER_ACCEPTED in allowed


def test_driver_flow_includes_arrived_restaurant():
    allowed = OrderService.DRIVER_TRANSITIONS[Order.Status.DRIVER_ACCEPTED]
    assert Order.Status.ARRIVED_AT_RESTAURANT in allowed
    assert Order.Status.PICKED_UP not in allowed


def test_assert_driver_transition_rejects_invalid():
    order = Order(status=Order.Status.DRIVER_ACCEPTED)
    try:
        OrderService.assert_driver_transition(order, Order.Status.DELIVERED)
        assert False, "expected ValueError"
    except ValueError as exc:
        assert "Invalid driver status transition" in str(exc)


def test_ready_can_be_claimed_to_driver_accepted():
    allowed = OrderService.DRIVER_TRANSITIONS[Order.Status.READY]
    assert Order.Status.DRIVER_ACCEPTED in allowed
