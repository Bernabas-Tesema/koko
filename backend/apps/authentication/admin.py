from django.contrib import admin

from apps.authentication.models import OTPVerification, RefreshTokenRecord


@admin.register(OTPVerification)
class OTPVerificationAdmin(admin.ModelAdmin):
    list_display = ("phone", "purpose", "code", "is_used", "attempts", "expires_at", "created_at")
    list_filter = ("purpose", "is_used")
    search_fields = ("phone", "code")
    readonly_fields = ("created_at", "updated_at")


@admin.register(RefreshTokenRecord)
class RefreshTokenRecordAdmin(admin.ModelAdmin):
    list_display = ("user", "jti", "expires_at", "revoked_at", "ip_address", "created_at")
    list_filter = ("revoked_at",)
    search_fields = ("user__phone", "jti")
    readonly_fields = ("created_at", "updated_at", "token_hash")
