from datetime import datetime, timedelta

from celery import shared_task
from django.db.models import Avg, DurationField, ExpressionWrapper, F, Sum
from django.utils import timezone

from apps.analytics.models import DailyMetric
from apps.orders.models import Order
from apps.users.models import Role, User


@shared_task
def compute_daily_metrics(date_str: str | None = None):
    if date_str:
        day = datetime.fromisoformat(date_str).date()
    else:
        day = timezone.localdate() - timedelta(days=1)

    start = timezone.make_aware(datetime.combine(day, datetime.min.time()))
    end = start + timedelta(days=1)

    base = Order.objects.filter(created_at__gte=start, created_at__lt=end)
    restaurant_ids = list(base.values_list("restaurant_id", flat=True).distinct())

    customer_role = Role.objects.filter(code=Role.Code.CUSTOMER).first()
    business_role = Role.objects.filter(code=Role.Code.BUSINESS_OWNER).first()
    new_customers = (
        User.objects.filter(role=customer_role, created_at__gte=start, created_at__lt=end).count()
        if customer_role
        else 0
    )
    new_businesses = (
        User.objects.filter(role=business_role, created_at__gte=start, created_at__lt=end).count()
        if business_role
        else 0
    )

    _upsert_metric(day, None, base, new_customers, new_businesses)

    for restaurant_id in restaurant_ids:
        qs = base.filter(restaurant_id=restaurant_id)
        _upsert_metric(day, restaurant_id, qs, 0, 0)

    return {"date": str(day), "restaurants": len(restaurant_ids)}


def _upsert_metric(day, restaurant_id, qs, new_customers, new_businesses):
    completed = qs.filter(status=Order.Status.DELIVERED)
    cancelled = qs.filter(status__in=[Order.Status.CANCELLED, Order.Status.REJECTED])
    revenue = completed.aggregate(total=Sum("total_amount"))["total"] or 0
    avg_delivery = completed.filter(delivered_at__isnull=False, accepted_at__isnull=False).annotate(
        duration=ExpressionWrapper(F("delivered_at") - F("accepted_at"), output_field=DurationField())
    ).aggregate(avg=Avg("duration"))
    avg_minutes = None
    if avg_delivery["avg"]:
        avg_minutes = avg_delivery["avg"].total_seconds() / 60

    DailyMetric.objects.update_or_create(
        date=day,
        restaurant_id=restaurant_id,
        defaults={
            "orders_count": qs.count(),
            "completed_orders": completed.count(),
            "cancelled_orders": cancelled.count(),
            "revenue": revenue,
            "avg_delivery_minutes": avg_minutes,
            "new_customers": new_customers,
            "new_businesses": new_businesses,
        },
    )
