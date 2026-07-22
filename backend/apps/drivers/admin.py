from django.contrib import admin

from apps.drivers.models import DriverLocationHistory, DriverProfile


@admin.register(DriverProfile)
class DriverProfileAdmin(admin.ModelAdmin):
    list_display = (
        "user",
        "vehicle_type",
        "plate_number",
        "status",
        "rating",
        "total_deliveries",
        "approved_at",
    )
    list_filter = ("status", "vehicle_type")
    search_fields = ("user__phone", "user__full_name", "plate_number", "national_id")
    raw_id_fields = ("user",)


@admin.register(DriverLocationHistory)
class DriverLocationHistoryAdmin(admin.ModelAdmin):
    list_display = ("driver", "order", "latitude", "longitude", "recorded_at")
    list_filter = ("recorded_at",)
    raw_id_fields = ("driver", "order")
    readonly_fields = ("recorded_at", "created_at", "updated_at")
