from celery import shared_task


@shared_task
def expire_gifts():
    from apps.rewards.services import RewardService

    return RewardService.expire_old()
