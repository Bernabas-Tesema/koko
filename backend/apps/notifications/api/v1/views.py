from django.utils import timezone
from rest_framework import status
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive
from apps.common.responses import success_response
from apps.notifications.api.v1.serializers import NotificationSerializer
from apps.notifications.models import Notification
from apps.notifications.services import NotificationService


class NotificationListView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def get(self, request):
        qs = Notification.objects.filter(user=request.user).order_by("-created_at")
        unread_only = request.query_params.get("unread")
        if unread_only in ("1", "true", "True"):
            qs = qs.filter(is_read=False)
        return success_response(NotificationSerializer(qs[:100], many=True).data)


class NotificationMarkReadView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def post(self, request, notification_id):
        notification = Notification.objects.filter(id=notification_id, user=request.user).first()
        if not notification:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        NotificationService.mark_read(notification)
        return success_response(NotificationSerializer(notification).data)


class NotificationMarkAllReadView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def post(self, request):
        updated = Notification.objects.filter(user=request.user, is_read=False).update(
            is_read=True,
            read_at=timezone.now(),
        )
        return success_response({"updated": updated})
