from celery import shared_task
from django.utils import timezone

from apps.drivers.services import DriverAssignmentService
from apps.orders.models import Order


@shared_task
def auto_assign_driver_task(order_id: str):
    order = Order.objects.select_related("restaurant", "driver").filter(id=order_id).first()
    if not order:
        return {"assigned": False, "reason": "not_found"}
    if order.driver_id:
        return {"assigned": False, "reason": "already_assigned"}
    if order.status not in (Order.Status.READY, Order.Status.PREPARING, Order.Status.ACCEPTED):
        return {"assigned": False, "reason": "invalid_status"}
    driver = DriverAssignmentService.auto_assign(order)
    return {"assigned": bool(driver), "driver_id": str(driver.id) if driver else None}


@shared_task
def process_scheduled_orders():
    now = timezone.now()
    due = Order.objects.filter(
        scheduled_for__isnull=False,
        scheduled_for__lte=now,
        status=Order.Status.PENDING,
    ).select_related("restaurant")[:100]
    processed = 0
    for order in due:
        from apps.notifications.services import NotificationService

        NotificationService.notify_user(
            order.restaurant.owner,
            title="Scheduled Order Due",
            body=f"Scheduled order {order.order_number} is ready for preparation",
            data={"order_id": str(order.id)},
            audience="business",
        )
        processed += 1

    ready = Order.objects.filter(
        status=Order.Status.READY,
        driver__isnull=True,
    ).select_related("restaurant")[:50]
    assigned = 0
    for order in ready:
        if order.scheduled_for and order.scheduled_for > now:
            continue
        if DriverAssignmentService.auto_assign(order):
            assigned += 1

    return {"scheduled_notified": processed, "drivers_assigned": assigned}


@shared_task
def expire_unpaid_orders():
    from apps.orders.services import OrderService

    return {"expired": OrderService.expire_unpaid()}


@shared_task
def auto_cancel_unaccepted_orders():
    from apps.orders.services import OrderService

    return {"cancelled": OrderService.auto_cancel_unaccepted()}
