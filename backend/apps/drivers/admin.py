from django.contrib import admin, messages

from apps.authentication.services import AuthService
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
    actions = ("approve_drivers", "resend_activation_otp")

    @admin.action(description="Approve selected drivers")
    def approve_drivers(self, request, queryset):
        for driver in queryset.filter(status=DriverProfile.Status.PENDING):
            driver.approve()
        self.message_user(request, "Approved pending drivers.", messages.SUCCESS)

    @admin.action(description="Resend activation OTP")
    def resend_activation_otp(self, request, queryset):
        for driver in queryset.select_related("user"):
            user = driver.user
            if not user.admin_issued:
                self.message_user(
                    request,
                    f"{user.phone}: not an admin-issued account",
                    messages.WARNING,
                )
                continue
            try:
                otp = AuthService.request_activation_otp(user.phone)
                self.message_user(
                    request,
                    f"{user.phone}: OTP sent" + (f" (debug {otp.code})" if otp else ""),
                    messages.SUCCESS,
                )
            except ValueError as exc:
                self.message_user(request, f"{user.phone}: {exc}", messages.ERROR)


@admin.register(DriverLocationHistory)
class DriverLocationHistoryAdmin(admin.ModelAdmin):
    list_display = ("driver", "order", "latitude", "longitude", "recorded_at")
    list_filter = ("recorded_at",)
    raw_id_fields = ("driver", "order")
    readonly_fields = ("recorded_at", "created_at", "updated_at")
