from django.contrib import admin

from apps.core.models import AppSetting, ReferralReward


@admin.register(AppSetting)
class AppSettingAdmin(admin.ModelAdmin):
    list_display = ("key", "description", "updated_at")
    search_fields = ("key", "description")


@admin.register(ReferralReward)
class ReferralRewardAdmin(admin.ModelAdmin):
    list_display = ("referrer", "referred", "reward_amount", "is_claimed", "created_at")
    list_filter = ("is_claimed",)
    raw_id_fields = ("referrer", "referred")
