from django.db import transaction
from django.db.models.signals import post_save
from django.dispatch import receiver

from apps.users.models import CustomerProfile


@receiver(post_save, sender=CustomerProfile)
def welcome_gift(sender, instance, created, **kwargs):
    """New customers automatically receive every live "welcome" gift."""
    if not created or kwargs.get("raw"):
        return
    from apps.rewards.services import RewardService

    transaction.on_commit(lambda: RewardService.grant_by_trigger("welcome", instance, note="Welcome to KOKO"))
