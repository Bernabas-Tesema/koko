from django.contrib import admin, messages

from apps.authentication.services import AuthService
from apps.users.models import (
    BusinessProfile,
    CustomerAddress,
    CustomerProfile,
    DeviceToken,
    FavoriteFood,
    FavoriteRestaurant,
    Permission,
    Role,
    User,
)


@admin.register(Role)
class RoleAdmin(admin.ModelAdmin):
    list_display = ("code", "name", "created_at")
    search_fields = ("code", "name")


@admin.register(Permission)
class PermissionAdmin(admin.ModelAdmin):
    list_display = ("codename", "name", "created_at")
    search_fields = ("codename", "name")
    filter_horizontal = ("roles",)


@admin.register(User)
class UserAdmin(admin.ModelAdmin):
    list_display = (
        "phone",
        "full_name",
        "email",
        "role",
        "status",
        "admin_issued",
        "phone_verified",
        "is_active",
        "created_at",
    )
    list_filter = ("status", "role", "is_active", "phone_verified", "admin_issued")
    search_fields = ("phone", "full_name", "email", "referral_code")
    readonly_fields = ("referral_code", "created_at", "updated_at", "last_login_at")
    ordering = ("-created_at",)
    actions = ("resend_activation_otp",)

    @admin.action(description="Resend activation OTP (admin-issued accounts)")
    def resend_activation_otp(self, request, queryset):
        sent = 0
        for user in queryset.filter(admin_issued=True):
            try:
                otp = AuthService.request_activation_otp(user.phone)
                sent += 1
                self.message_user(
                    request,
                    f"{user.phone}: OTP sent" + (f" (debug {otp.code})" if otp else ""),
                    messages.SUCCESS,
                )
            except ValueError as exc:
                self.message_user(request, f"{user.phone}: {exc}", messages.ERROR)
        if not sent:
            self.message_user(request, "No activation OTPs sent.", messages.WARNING)


@admin.register(CustomerProfile)
class CustomerProfileAdmin(admin.ModelAdmin):
    list_display = ("user", "default_city", "gender", "created_at")
    search_fields = ("user__phone", "user__full_name")
    list_filter = ("default_city", "gender")


@admin.register(BusinessProfile)
class BusinessProfileAdmin(admin.ModelAdmin):
    list_display = (
        "business_name",
        "owner_name",
        "business_type",
        "approval_status",
        "tin_number",
        "created_at",
    )
    list_filter = ("approval_status", "business_type")
    search_fields = ("business_name", "owner_name", "tin_number", "user__phone")
    readonly_fields = ("approved_at", "created_at", "updated_at")
    actions = ("approve_businesses", "resend_owner_activation_otp")

    @admin.action(description="Approve selected businesses")
    def approve_businesses(self, request, queryset):
        for profile in queryset.filter(approval_status=BusinessProfile.ApprovalStatus.PENDING):
            profile.approve()

    @admin.action(description="Resend owner activation OTP")
    def resend_owner_activation_otp(self, request, queryset):
        for profile in queryset.select_related("user"):
            user = profile.user
            if not user.admin_issued:
                self.message_user(
                    request,
                    f"{profile.business_name}: not an admin-issued account",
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


@admin.register(CustomerAddress)
class CustomerAddressAdmin(admin.ModelAdmin):
    list_display = ("customer", "label", "address_line", "is_default", "created_at")
    list_filter = ("label", "is_default")
    search_fields = ("address_line", "customer__user__phone")


@admin.register(FavoriteRestaurant)
class FavoriteRestaurantAdmin(admin.ModelAdmin):
    list_display = ("customer", "restaurant", "created_at")
    search_fields = ("customer__user__phone", "restaurant__name")


@admin.register(FavoriteFood)
class FavoriteFoodAdmin(admin.ModelAdmin):
    list_display = ("customer", "food", "created_at")
    search_fields = ("customer__user__phone", "food__name")


@admin.register(DeviceToken)
class DeviceTokenAdmin(admin.ModelAdmin):
    list_display = ("user", "platform", "is_active", "created_at")
    list_filter = ("platform", "is_active")
    search_fields = ("user__phone", "token")
