from django.db import models

from apps.common.models import SoftDeleteModel


class AppSetting(SoftDeleteModel):
    key = models.CharField(max_length=100, unique=True)
    value = models.JSONField(default=dict)
    description = models.CharField(max_length=255, blank=True)

    def __str__(self):
        return self.key


class ReferralReward(SoftDeleteModel):
    referrer = models.ForeignKey(
        "users.User", on_delete=models.CASCADE, related_name="referral_rewards_given"
    )
    referred = models.ForeignKey(
        "users.User", on_delete=models.CASCADE, related_name="referral_rewards_received"
    )
    reward_amount = models.DecimalField(max_digits=10, decimal_places=2, default=0)
    is_claimed = models.BooleanField(default=False)
