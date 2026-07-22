from celery import shared_task


@shared_task(bind=True, max_retries=3)
def send_fcm_notification(self, notification_id: str):
    from apps.notifications.models import Notification
    from apps.users.models import DeviceToken

    try:
        notification = Notification.objects.select_related("user").get(id=notification_id)
    except Notification.DoesNotExist:
        return

    if not notification.user_id:
        return

    tokens = list(
        DeviceToken.objects.filter(user=notification.user, is_active=True).values_list("token", flat=True)
    )
    if not tokens:
        return

    try:
        import firebase_admin
        from firebase_admin import messaging

        if not firebase_admin._apps:
            # Credentials configured via GOOGLE_APPLICATION_CREDENTIALS or skipped in local.
            return

        message = messaging.MulticastMessage(
            notification=messaging.Notification(title=notification.title, body=notification.body),
            data={k: str(v) for k, v in (notification.data or {}).items()},
            tokens=tokens,
        )
        messaging.send_each_for_multicast(message)
        notification.fcm_sent = True
        notification.save(update_fields=["fcm_sent", "updated_at"])
    except Exception as exc:
        raise self.retry(exc=exc, countdown=30)
