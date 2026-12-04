from django.utils import timezone

from apps.common.i18n import t_user
from apps.notifications.models import Notification
from apps.notifications.tasks import send_fcm_notification


class NotificationService:
    @staticmethod
    def notify_user(user, *, title, body, data=None, audience="customer"):
        if user is None:
            return None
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
    def notify_key(user, key: str, *, data=None, audience="customer", **params):
        """Send a notification whose title/body come from the bilingual catalog
        (``<key>.title`` / ``<key>.body``) in the recipient's language."""
        if user is None:
            return None
        title = t_user(user, f"{key}.title", **params)
        body = t_user(user, f"{key}.body", **params)
        return NotificationService.notify_user(user, title=title, body=body, data=data, audience=audience)

    # Customer-facing statuses that produce a push notification.
    CUSTOMER_STATUS_KEYS = {
        "accepted": "order.accepted",
        "preparing": "order.preparing",
        "driver_accepted": "order.driver_accepted",
        "picked_up": "order.picked_up",
        "arrived_at_customer": "order.arrived_at_customer",
        "delivered": "order.delivered",
        "cancelled": "order.cancelled",
        "rejected": "order.rejected",
    }

    @staticmethod
    def _params(order):
        driver_name = ""
        if order.driver_id and getattr(order.driver, "user", None):
            driver_name = order.driver.user.full_name
        return {
            "order_number": order.order_number,
            "restaurant": order.restaurant.name,
            "driver": driver_name or "Your driver",
            "pin": order.delivery_pin or "-",
            "total": f"{order.total_amount:.2f}",
            "reason": order.cancellation_reason or "",
        }

    @staticmethod
    def notify_order_status(order):
        params = NotificationService._params(order)
        data = {"order_id": str(order.id), "status": order.status, "type": "order_status"}
        key = NotificationService.CUSTOMER_STATUS_KEYS.get(order.status)
        if key:
            NotificationService.notify_key(order.customer.user, key, data=data, audience="customer", **params)

        if order.status in ("cancelled", "rejected"):
            if order.driver_id:
                NotificationService.notify_key(
                    order.driver.user, "driver.cancelled", data=data, audience="driver", **params
                )
            if order.status == "cancelled" and order.cancelled_by != "restaurant":
                NotificationService.notify_key(
                    order.restaurant.owner, "business.order_cancelled", data=data, audience="business", **params
                )

    @staticmethod
    def mark_read(notification: Notification):
        notification.is_read = True
        notification.read_at = timezone.now()
        notification.save(update_fields=["is_read", "read_at", "updated_at"])
