from datetime import timedelta
from decimal import Decimal

from django.conf import settings
from django.db.models import Avg, Count, DurationField, ExpressionWrapper, F, Q, Sum
from django.db.models.functions import TruncDate, TruncMonth, TruncWeek
from django.utils import timezone
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsSuperAdmin
from apps.common.responses import success_response
from apps.drivers.models import DriverProfile
from apps.orders.models import Order, OrderItem
from apps.restaurants.models import Restaurant
from apps.users.models import Role, User


def _period_bounds(period: str):
    now = timezone.now()
    if period == "weekly":
        start = now - timedelta(days=7)
    elif period == "monthly":
        start = now - timedelta(days=30)
    else:
        start = now - timedelta(days=1)
        period = "daily"
    return start, now, period


def _sales_queryset(start, end, restaurant_id=None):
    qs = Order.objects.filter(created_at__gte=start, created_at__lte=end)
    if restaurant_id:
        qs = qs.filter(restaurant_id=restaurant_id)
    return qs


class SalesAnalyticsView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def get(self, request, period="daily"):
        start, end, period = _period_bounds(period)
        restaurant_id = request.query_params.get("restaurant_id")
        if request.user.role_code == "business_owner":
            owned = list(Restaurant.objects.filter(owner=request.user).values_list("id", flat=True))
            owned_str = {str(i) for i in owned}
            if restaurant_id and restaurant_id not in owned_str:
                return success_response({"detail": "Forbidden"}, status=403)
            if not restaurant_id:
                qs = _sales_queryset(start, end).filter(restaurant_id__in=owned)
            else:
                qs = _sales_queryset(start, end, restaurant_id)
        elif request.user.role_code == "super_admin":
            qs = _sales_queryset(start, end, restaurant_id)
        else:
            return success_response({"detail": "Forbidden"}, status=403)

        trunc = {"daily": TruncDate, "weekly": TruncWeek, "monthly": TruncMonth}[period]
        series = (
            qs.annotate(bucket=trunc("created_at"))
            .values("bucket")
            .annotate(
                orders=Count("id"),
                revenue=Sum("total_amount"),
                completed=Count("id", filter=Q(status=Order.Status.DELIVERED)),
                cancelled=Count(
                    "id",
                    filter=Q(status__in=[Order.Status.CANCELLED, Order.Status.REJECTED]),
                ),
            )
            .order_by("bucket")
        )
        data = [
            {
                "period": row["bucket"].isoformat() if row["bucket"] else None,
                "orders": row["orders"],
                "revenue": str(row["revenue"] or 0),
                "completed": row["completed"],
                "cancelled": row["cancelled"],
            }
            for row in series
        ]
        totals = qs.aggregate(
            orders=Count("id"),
            revenue=Sum("total_amount"),
            completed=Count("id", filter=Q(status=Order.Status.DELIVERED)),
            cancelled=Count(
                "id",
                filter=Q(status__in=[Order.Status.CANCELLED, Order.Status.REJECTED]),
            ),
        )
        delivered = qs.filter(status=Order.Status.DELIVERED)
        financials = delivered.aggregate(
            gross_sales=Sum("subtotal"),
            discounts=Sum("discount_amount"),
            delivery_fees=Sum("delivery_fee"),
        )
        cancelled_qs = qs.filter(
            status__in=[Order.Status.CANCELLED, Order.Status.REJECTED, Order.Status.REFUNDED]
        )
        refunds = cancelled_qs.aggregate(v=Sum("subtotal"))["v"] or Decimal("0")
        gross = financials["gross_sales"] or Decimal("0")
        discounts = financials["discounts"] or Decimal("0")
        delivery_fees = financials["delivery_fees"] or Decimal("0")
        commission_rate = Decimal(str(getattr(settings, "PLATFORM_COMMISSION_RATE", 0.15)))
        after_discount = gross - discounts
        commission = (after_discount * commission_rate).quantize(Decimal("0.01"))
        net = after_discount - commission
        payment_breakdown = (
            delivered.values("payment__method")
            .annotate(amount=Sum("subtotal"))
            .order_by("-amount")
        )
        return success_response(
            {
                "period": period,
                "from": start.isoformat(),
                "to": end.isoformat(),
                "currency": "ETB",
                "totals": {
                    "orders": totals["orders"] or 0,
                    "revenue": str(totals["revenue"] or 0),
                    "completed": totals["completed"] or 0,
                    "cancelled": totals["cancelled"] or 0,
                    "gross_sales": str(gross),
                    "discounts": str(discounts),
                    "refunds": str(refunds),
                    "delivery_fees": str(delivery_fees),
                    "platform_commission": str(commission),
                    "platform_commission_rate": str(commission_rate),
                    "net_restaurant_earnings": str(net),
                },
                "by_payment_method": [
                    {
                        "method": row["payment__method"] or "unknown",
                        "amount": str(row["amount"] or 0),
                    }
                    for row in payment_breakdown
                ],
                "series": data,
            }
        )


class TopRestaurantsView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsSuperAdmin]

    def get(self, request):
        start, end, _ = _period_bounds(request.query_params.get("period", "monthly"))
        rows = (
            Order.objects.filter(created_at__gte=start, created_at__lte=end, status=Order.Status.DELIVERED)
            .values("restaurant_id", "restaurant__name")
            .annotate(orders=Count("id"), revenue=Sum("total_amount"))
            .order_by("-revenue")[:10]
        )
        return success_response(
            [
                {
                    "restaurant_id": str(r["restaurant_id"]),
                    "name": r["restaurant__name"],
                    "orders": r["orders"],
                    "revenue": str(r["revenue"] or 0),
                }
                for r in rows
            ]
        )


class TopFoodsView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def get(self, request):
        start, end, _ = _period_bounds(request.query_params.get("period", "monthly"))
        qs = OrderItem.objects.filter(
            order__created_at__gte=start,
            order__created_at__lte=end,
            order__status=Order.Status.DELIVERED,
        )
        if request.user.role_code == "business_owner":
            qs = qs.filter(order__restaurant__owner=request.user)
        elif request.user.role_code != "super_admin":
            return success_response({"detail": "Forbidden"}, status=403)
        rows = (
            qs.values("food_id", "food_name")
            .annotate(quantity=Sum("quantity"), revenue=Sum("line_total"))
            .order_by("-quantity")[:10]
        )
        return success_response(
            [
                {
                    "food_id": str(r["food_id"]),
                    "name": r["food_name"],
                    "quantity": r["quantity"],
                    "revenue": str(r["revenue"] or 0),
                }
                for r in rows
            ]
        )


class TopDriversView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsSuperAdmin]

    def get(self, request):
        start, end, _ = _period_bounds(request.query_params.get("period", "monthly"))
        rows = (
            Order.objects.filter(
                created_at__gte=start,
                created_at__lte=end,
                status=Order.Status.DELIVERED,
                driver__isnull=False,
            )
            .values("driver_id", "driver__user__full_name")
            .annotate(deliveries=Count("id"), rating=Avg("driver__rating"))
            .order_by("-deliveries")[:10]
        )
        return success_response(
            [
                {
                    "driver_id": str(r["driver_id"]),
                    "name": r["driver__user__full_name"],
                    "deliveries": r["deliveries"],
                    "rating": str(r["rating"] or 0),
                }
                for r in rows
            ]
        )


class OverviewAnalyticsView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsSuperAdmin]

    def get(self, request):
        start, end, period = _period_bounds(request.query_params.get("period", "monthly"))
        qs = Order.objects.filter(created_at__gte=start, created_at__lte=end)
        delivered = qs.filter(status=Order.Status.DELIVERED)
        avg_delivery = (
            delivered.filter(delivered_at__isnull=False, accepted_at__isnull=False)
            .annotate(
                duration=ExpressionWrapper(
                    F("delivered_at") - F("accepted_at"),
                    output_field=DurationField(),
                )
            )
            .aggregate(avg=Avg("duration"))
        )
        avg_minutes = None
        if avg_delivery["avg"]:
            avg_minutes = round(avg_delivery["avg"].total_seconds() / 60, 2)
        revenue = delivered.aggregate(total=Sum("total_amount"))["total"] or 0
        customer_role = Role.objects.filter(code=Role.Code.CUSTOMER).first()
        business_role = Role.objects.filter(code=Role.Code.BUSINESS_OWNER).first()
        new_customers = (
            User.objects.filter(role=customer_role, created_at__gte=start, created_at__lte=end).count()
            if customer_role
            else 0
        )
        new_businesses = (
            User.objects.filter(role=business_role, created_at__gte=start, created_at__lte=end).count()
            if business_role
            else 0
        )
        return success_response(
            {
                "period": period,
                "revenue": str(revenue),
                "completed_orders": delivered.count(),
                "cancelled_orders": qs.filter(
                    status__in=[Order.Status.CANCELLED, Order.Status.REJECTED]
                ).count(),
                "avg_delivery_minutes": avg_minutes,
                "customer_growth": new_customers,
                "business_growth": new_businesses,
                "active_drivers": DriverProfile.objects.filter(status=DriverProfile.Status.ONLINE).count(),
                "active_restaurants": Restaurant.objects.filter(is_open=True, is_active=True).count(),
            }
        )
