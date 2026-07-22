from django.utils import timezone

from apps.notifications.models import Notification
from apps.notifications.tasks import send_fcm_notification


class NotificationService:
    @staticmethod
    def notify_user(user, *, title, body, data=None, audience="customer"):
        notification = Notification.objects.create(
            user=user,
            audience=audience,
            title=title,
            body=body,
            data=data or {},
        )
        send_fcm_notification.delay(str(notification.id))
        return notification

    @staticmethod
    def notify_order_status(order):
        mapping = {
            "accepted": ("Order Accepted", "Your order was accepted"),
            "preparing": ("Preparing", "Your order is being prepared"),
            "driver_assigned": ("Driver Assigned", "A driver is on the way to pick up your order"),
            "delivered": ("Delivered", "Your order has been delivered"),
            "cancelled": ("Cancelled", "Your order was cancelled"),
        }
        if order.status in mapping:
            title, body = mapping[order.status]
            NotificationService.notify_user(
                order.customer.user,
                title=title,
                body=f"{body}: {order.order_number}",
                data={"order_id": str(order.id), "status": order.status},
                audience="customer",
            )
        if order.status == "cancelled" and order.driver_id:
            NotificationService.notify_user(
                order.driver.user,
                title="Delivery Cancelled",
                body=f"Delivery {order.order_number} was cancelled",
                data={"order_id": str(order.id)},
                audience="driver",
            )

    @staticmethod
    def mark_read(notification: Notification):
        notification.is_read = True
        notification.read_at = timezone.now()
        notification.save(update_fields=["is_read", "read_at", "updated_at"])

