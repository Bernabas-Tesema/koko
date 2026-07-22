from django.contrib import admin

from apps.notifications.models import BroadcastNotification, Notification


@admin.register(Notification)
class NotificationAdmin(admin.ModelAdmin):
    list_display = ("user", "audience", "title", "is_read", "fcm_sent", "created_at")
    list_filter = ("audience", "is_read", "fcm_sent")
    search_fields = ("title", "body", "user__phone")
    raw_id_fields = ("user",)


@admin.register(BroadcastNotification)
class BroadcastNotificationAdmin(admin.ModelAdmin):
    list_display = ("title", "audience", "sent_count", "created_by", "created_at")
    list_filter = ("audience",)
    search_fields = ("title", "body")
    raw_id_fields = ("created_by",)
