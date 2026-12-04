"""Admin endpoints that power the React admin console (admin-web/)."""

from datetime import timedelta
from decimal import Decimal

from django.db import transaction
from django.db.models import Avg, Count, DurationField, ExpressionWrapper, F, Q, Sum
from django.db.models.functions import TruncDate
from django.utils import timezone
from rest_framework import serializers, status
from rest_framework.views import APIView

from apps.common.models import AuditLog
from apps.common.responses import success_response
from apps.dashboard.api.v1.serializers import AdminOrderSerializer, AdminUserSerializer
from apps.dashboard.api.v1.views import AdminPermissionMixin, _error
from apps.drivers.models import DriverProfile
from apps.foods.models import FoodItem
from apps.orders.models import Order
from apps.orders.services import ACTIVE_STATUSES, OrderService
from apps.payments.models import Payment, Transaction, Wallet, WithdrawalRequest
from apps.reviews.models import DriverReview, RestaurantReview
from apps.restaurants.models import Restaurant
from apps.support.models import SupportTicket, TicketMessage
from apps.users.models import BusinessProfile, User


def _limit(request, default=200, maximum=500):
    try:
        return max(1, min(int(request.query_params.get("limit", default)), maximum))
    except ValueError:
        return default


# --------------------------------------------------------------------------- dashboard
class AdminDashboardView(AdminPermissionMixin, APIView):
    def get(self, request):
        now = timezone.now()
        today = timezone.localtime(now).replace(hour=0, minute=0, second=0, microsecond=0)
        days = max(7, min(int(request.query_params.get("days", 14) or 14), 90))
        since = today - timedelta(days=days - 1)

        delivered = Order.objects.filter(status=Order.Status.DELIVERED)
        today_orders = Order.objects.filter(created_at__gte=today).exclude(status=Order.Status.AWAITING_PAYMENT)
        yesterday_orders = Order.objects.filter(
            created_at__gte=today - timedelta(days=1), created_at__lt=today
        ).exclude(status=Order.Status.AWAITING_PAYMENT)

        def money(qs, field="total_amount"):
            return str(qs.aggregate(t=Sum(field))["t"] or Decimal("0"))

        avg_delivery = (
            delivered.filter(delivered_at__isnull=False, confirmed_at__isnull=False, delivered_at__gte=since)
            .annotate(d=ExpressionWrapper(F("delivered_at") - F("confirmed_at"), output_field=DurationField()))
            .aggregate(a=Avg("d"))["a"]
        )

        series_qs = (
            Order.objects.filter(created_at__gte=since)
            .exclude(status=Order.Status.AWAITING_PAYMENT)
            .annotate(day=TruncDate("created_at"))
            .values("day")
            .annotate(
                orders=Count("id"),
                delivered=Count("id", filter=Q(status=Order.Status.DELIVERED)),
                cancelled=Count("id", filter=Q(status__in=[Order.Status.CANCELLED, Order.Status.REJECTED])),
                revenue=Sum("total_amount", filter=Q(status=Order.Status.DELIVERED)),
                commission=Sum("platform_commission", filter=Q(status=Order.Status.DELIVERED)),
            )
        )
        by_day = {row["day"]: row for row in series_qs}
        series = []
        for i in range(days):
            day = (since + timedelta(days=i)).date()
            row = by_day.get(day, {})
            series.append(
                {
                    "date": day.isoformat(),
                    "orders": row.get("orders", 0),
                    "delivered": row.get("delivered", 0),
                    "cancelled": row.get("cancelled", 0),
                    "revenue": str(row.get("revenue") or 0),
                    "commission": str(row.get("commission") or 0),
                }
            )

        top_restaurants = list(
            delivered.filter(delivered_at__gte=since)
            .values("restaurant_id", "restaurant__name")
            .annotate(orders=Count("id"), revenue=Sum("total_amount"))
            .order_by("-revenue")[:6]
        )
        payment_mix = list(
            Payment.objects.filter(created_at__gte=since, status=Payment.Status.PAID)
            .values("method")
            .annotate(count=Count("id"), amount=Sum("amount"))
            .order_by("-amount")
        )
        recent = Order.objects.select_related("customer__user", "restaurant", "driver__user", "payment").order_by(
            "-created_at"
        )[:8]

        return success_response(
            {
                "kpis": {
                    "orders_today": today_orders.count(),
                    "orders_yesterday": yesterday_orders.count(),
                    "revenue_today": money(today_orders.filter(status=Order.Status.DELIVERED)),
                    "revenue_period": money(delivered.filter(delivered_at__gte=since)),
                    "commission_period": money(delivered.filter(delivered_at__gte=since), "platform_commission"),
                    "active_orders": Order.objects.filter(status__in=ACTIVE_STATUSES)
                    .exclude(status=Order.Status.AWAITING_PAYMENT)
                    .count(),
                    "awaiting_payment": Order.objects.filter(status=Order.Status.AWAITING_PAYMENT).count(),
                    "online_drivers": DriverProfile.objects.filter(status=DriverProfile.Status.ONLINE).count(),
                    "open_restaurants": Restaurant.objects.filter(is_open=True, is_active=True).count(),
                    "pending_businesses": BusinessProfile.objects.filter(approval_status="pending").count(),
                    "pending_drivers": DriverProfile.objects.filter(status=DriverProfile.Status.PENDING).count(),
                    "pending_withdrawals": WithdrawalRequest.objects.filter(status="pending").count(),
                    "open_tickets": SupportTicket.objects.filter(status__in=["open", "in_progress"]).count(),
                    "customers": User.objects.filter(role__code="customer").count(),
                    "avg_delivery_minutes": round(avg_delivery.total_seconds() / 60, 1) if avg_delivery else None,
                    "cancellation_rate": _rate(
                        Order.objects.filter(created_at__gte=since, status__in=["cancelled", "rejected"]).count(),
                        Order.objects.filter(created_at__gte=since).exclude(status="awaiting_payment").count(),
                    ),
                },
                "series": series,
                "status_breakdown": list(
                    Order.objects.filter(status__in=ACTIVE_STATUSES)
                    .values("status")
                    .annotate(count=Count("id"))
                    .order_by("-count")
                ),
                "top_restaurants": [
                    {
                        "id": str(r["restaurant_id"]),
                        "name": r["restaurant__name"],
                        "orders": r["orders"],
                        "revenue": str(r["revenue"] or 0),
                    }
                    for r in top_restaurants
                ],
                "payment_mix": [
                    {"method": p["method"], "count": p["count"], "amount": str(p["amount"] or 0)} for p in payment_mix
                ],
                "recent_orders": AdminOrderSerializer(recent, many=True).data,
                "generated_at": now.isoformat(),
            }
        )


def _rate(part, whole):
    return round(part * 100 / whole, 1) if whole else 0


class AdminLiveMapView(AdminPermissionMixin, APIView):
    """Active orders + online drivers with coordinates for the live map."""

    def get(self, request):
        orders = (
            Order.objects.filter(status__in=ACTIVE_STATUSES)
            .exclude(status=Order.Status.AWAITING_PAYMENT)
            .select_related("restaurant", "driver__user", "customer__user")[:300]
        )
        drivers = DriverProfile.objects.filter(
            status__in=[DriverProfile.Status.ONLINE], current_latitude__isnull=False
        ).select_related("user")[:500]
        return success_response(
            {
                "orders": [
                    {
                        "id": str(o.id),
                        "order_number": o.order_number,
                        "status": o.status,
                        "restaurant": o.restaurant.name,
                        "restaurant_lat": o.restaurant.latitude,
                        "restaurant_lng": o.restaurant.longitude,
                        "customer": o.customer.user.full_name,
                        "delivery_lat": o.delivery_latitude,
                        "delivery_lng": o.delivery_longitude,
                        "driver_id": str(o.driver_id) if o.driver_id else None,
                        "total": str(o.total_amount),
                        "created_at": o.created_at.isoformat(),
                    }
                    for o in orders
                ],
                "drivers": [
                    {
                        "id": str(d.id),
                        "name": d.user.full_name,
                        "phone": d.user.phone,
                        "vehicle_type": d.vehicle_type,
                        "lat": d.current_latitude,
                        "lng": d.current_longitude,
                        "last_location_at": d.last_location_at.isoformat() if d.last_location_at else None,
                        "busy": Order.objects.filter(driver=d, status__in=ACTIVE_STATUSES).exists(),
                    }
                    for d in drivers
                ],
            }
        )


# --------------------------------------------------------------------------- orders
class AdminOrderRefundView(AdminPermissionMixin, APIView):
    def post(self, request, order_id):
        from apps.payments.services import PaymentService

        order = Order.objects.select_related("payment").filter(id=order_id).first()
        if not order:
            return _error("Order not found", status.HTTP_404_NOT_FOUND)
        payment = getattr(order, "payment", None)
        if not payment or payment.status != Payment.Status.PAID or payment.method == Payment.Method.COD:
            return _error("Only paid online payments can be refunded")
        amount = request.data.get("amount")
        try:
            amount = Decimal(str(amount)) if amount not in (None, "") else None
        except Exception:  # noqa: BLE001
            return _error("Invalid amount")
        if amount is not None and (amount <= 0 or amount > payment.amount):
            return _error("Refund amount must be between 0 and the paid amount")
        payment = PaymentService.refund(payment, amount=amount, reason=request.data.get("reason", "Admin refund"))
        if payment.status != Payment.Status.REFUNDED:
            return _error(payment.failure_reason or "Refund failed")
        return success_response({"status": payment.status, "refund_amount": str(payment.refund_amount)})


class AdminAssignDriverView(AdminPermissionMixin, APIView):
    def post(self, request, order_id):
        order = Order.objects.select_related("restaurant").filter(id=order_id).first()
        driver = DriverProfile.objects.select_related("user").filter(id=request.data.get("driver_id")).first()
        if not order or not driver:
            return _error("Order or driver not found", status.HTTP_404_NOT_FOUND)
        if order.status not in (Order.Status.READY, Order.Status.PREPARING, Order.Status.ACCEPTED):
            return _error("Drivers can be assigned once the restaurant accepted the order")
        if order.driver_id:
            return _error("Order already has a driver")
        with transaction.atomic():
            order.driver = driver
            order.save(update_fields=["driver", "updated_at"])
        if order.status == Order.Status.READY:
            OrderService.update_status(order, Order.Status.DRIVER_ASSIGNED, user=request.user, note="Assigned by admin")
        from apps.notifications.services import NotificationService

        NotificationService.notify_user(
            driver.user,
            title="New delivery assigned",
            body=f"KOKO assigned you order {order.order_number} from {order.restaurant.name}",
            data={"order_id": str(order.id), "type": "assigned"},
            audience="driver",
        )
        order.refresh_from_db()
        return success_response(AdminOrderSerializer(order).data)


# --------------------------------------------------------------------------- users
class AdminUserListView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = User.objects.select_related("role").order_by("-created_at")
        role = request.query_params.get("role")
        if role:
            qs = qs.filter(role__code=role)
        st = request.query_params.get("status")
        if st:
            qs = qs.filter(status=st)
        search = (request.query_params.get("search") or "").strip()
        if search:
            qs = qs.filter(Q(full_name__icontains=search) | Q(phone__icontains=search) | Q(email__icontains=search))
        return success_response(AdminUserSerializer(qs[: _limit(request)], many=True).data)


class AdminUserActivateView(AdminPermissionMixin, APIView):
    def post(self, request, user_id):
        user = User.objects.filter(id=user_id).first()
        if not user:
            return _error("User not found", status.HTTP_404_NOT_FOUND)
        user.status = User.Status.ACTIVE
        user.is_active = True
        user.save(update_fields=["status", "is_active", "updated_at"])
        driver = getattr(user, "driver_profile", None)
        if driver and driver.status == DriverProfile.Status.SUSPENDED:
            driver.status = DriverProfile.Status.OFFLINE
            driver.save(update_fields=["status", "updated_at"])
        business = getattr(user, "business_profile", None)
        if business and business.approval_status == BusinessProfile.ApprovalStatus.SUSPENDED:
            business.approval_status = BusinessProfile.ApprovalStatus.APPROVED
            business.save(update_fields=["approval_status", "updated_at"])
        return success_response(AdminUserSerializer(user).data)


# --------------------------------------------------------------------------- foods
class AdminFoodSerializer(serializers.ModelSerializer):
    restaurant_name = serializers.CharField(source="restaurant.name", read_only=True)
    category_name = serializers.CharField(source="category.name", read_only=True)
    image = serializers.SerializerMethodField()

    class Meta:
        model = FoodItem
        fields = (
            "id",
            "name",
            "description",
            "price",
            "discount_price",
            "restaurant",
            "restaurant_name",
            "category",
            "category_name",
            "is_available",
            "is_popular",
            "is_recommended",
            "stock",
            "rating",
            "rating_count",
            "image",
            "created_at",
        )
        read_only_fields = ("restaurant", "category", "rating", "rating_count", "created_at")

    def get_image(self, obj):
        img = obj.images.filter(is_primary=True).first() or obj.images.first()
        return img.image.url if img and img.image else None


class AdminFoodListView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = FoodItem.objects.select_related("restaurant", "category").prefetch_related("images").order_by(
            "restaurant__name", "name"
        )
        if request.query_params.get("restaurant"):
            qs = qs.filter(restaurant_id=request.query_params["restaurant"])
        search = (request.query_params.get("search") or "").strip()
        if search:
            qs = qs.filter(Q(name__icontains=search) | Q(restaurant__name__icontains=search))
        return success_response(AdminFoodSerializer(qs[: _limit(request, 300)], many=True).data)


class AdminFoodDetailView(AdminPermissionMixin, APIView):
    def patch(self, request, food_id):
        food = FoodItem.objects.filter(id=food_id).first()
        if not food:
            return _error("Not found", status.HTTP_404_NOT_FOUND)
        ser = AdminFoodSerializer(food, data=request.data, partial=True)
        ser.is_valid(raise_exception=True)
        ser.save()
        return success_response(ser.data)

    def delete(self, request, food_id):
        food = FoodItem.objects.filter(id=food_id).first()
        if not food:
            return _error("Not found", status.HTTP_404_NOT_FOUND)
        food.delete()
        return success_response({"deleted": True})


# --------------------------------------------------------------------------- money
class AdminWithdrawalSerializer(serializers.ModelSerializer):
    user_name = serializers.CharField(source="wallet.user.full_name", read_only=True)
    user_phone = serializers.CharField(source="wallet.user.phone", read_only=True)
    user_role = serializers.CharField(source="wallet.user.role_code", read_only=True)
    wallet_balance = serializers.DecimalField(source="wallet.balance", max_digits=12, decimal_places=2, read_only=True)

    class Meta:
        model = WithdrawalRequest
        fields = (
            "id",
            "user_name",
            "user_phone",
            "user_role",
            "wallet_balance",
            "amount",
            "account_name",
            "account_number",
            "bank_name",
            "status",
            "note",
            "created_at",
            "updated_at",
        )


class AdminWithdrawalListView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = WithdrawalRequest.objects.select_related("wallet__user__role").order_by("-created_at")
        if request.query_params.get("status"):
            qs = qs.filter(status=request.query_params["status"])
        return success_response(AdminWithdrawalSerializer(qs[: _limit(request)], many=True).data)


class AdminWithdrawalActionView(AdminPermissionMixin, APIView):
    """approve → paid, or reject (money goes back to the wallet)."""

    TRANSITIONS = {"approve": ("pending", "approved"), "pay": ("approved", "paid"), "reject": ("pending", "rejected")}

    @transaction.atomic
    def post(self, request, withdrawal_id, action):
        if action not in self.TRANSITIONS:
            return _error("Unknown action")
        wd = WithdrawalRequest.objects.select_for_update().select_related("wallet__user").filter(id=withdrawal_id).first()
        if not wd:
            return _error("Not found", status.HTTP_404_NOT_FOUND)
        source, target = self.TRANSITIONS[action]
        if action == "pay" and wd.status == "pending":
            source = "pending"  # allow one-step "mark paid"
        if wd.status != source:
            return _error(f"Withdrawal is {wd.status}")
        wd.status = target
        wd.note = request.data.get("note", wd.note)
        wd.save(update_fields=["status", "note", "updated_at"])
        Transaction.objects.filter(reference=str(wd.id), tx_type=Transaction.TxType.WITHDRAWAL).update(
            status="completed" if target == "paid" else ("failed" if target == "rejected" else "pending")
        )
        if target == "rejected":
            wallet = Wallet.objects.select_for_update().get(pk=wd.wallet_id)
            wallet.balance = F("balance") + wd.amount
            wallet.save(update_fields=["balance", "updated_at"])
            wallet.refresh_from_db()
            Transaction.objects.create(
                user=wd.wallet.user,
                tx_type=Transaction.TxType.REFUND,
                amount=wd.amount,
                balance_after=wallet.balance,
                reference=str(wd.id),
                metadata={"type": "withdrawal_rejected"},
            )
        return success_response(AdminWithdrawalSerializer(wd).data)


class AdminDriverCashView(AdminPermissionMixin, APIView):
    """Drivers' cash-on-delivery balances; POST records a cash hand-over to KOKO."""

    def get(self, request):
        rows = []
        for d in DriverProfile.objects.select_related("user").order_by("user__full_name")[:500]:
            wallet = Wallet.objects.filter(user=d.user).first()
            rows.append(
                {
                    "driver_id": str(d.id),
                    "name": d.user.full_name,
                    "phone": d.user.phone,
                    "status": d.status,
                    "balance": str(wallet.balance if wallet else 0),
                    "total_deliveries": d.total_deliveries,
                }
            )
        rows.sort(key=lambda r: Decimal(r["balance"]))
        return success_response(rows)

    def post(self, request):
        from apps.drivers.services import WalletService

        driver = DriverProfile.objects.select_related("user").filter(id=request.data.get("driver_id")).first()
        if not driver:
            return _error("Driver not found", status.HTTP_404_NOT_FOUND)
        try:
            amount = Decimal(str(request.data.get("amount")))
        except Exception:  # noqa: BLE001
            return _error("Invalid amount")
        if amount <= 0:
            return _error("Amount must be positive")
        tx = WalletService.credit(
            driver.user,
            amount,
            reference=request.data.get("reference", "cash-handover"),
            metadata={"type": "cash_settlement", "by": str(request.user.id)},
        )
        Transaction.objects.filter(pk=tx.pk).update(tx_type=Transaction.TxType.CASH_SETTLEMENT)
        return success_response({"balance": str(tx.balance_after)})


class AdminTransactionListView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = Transaction.objects.select_related("user").order_by("-created_at")
        if request.query_params.get("type"):
            qs = qs.filter(tx_type=request.query_params["type"])
        return success_response(
            [
                {
                    "id": str(t.id),
                    "user": t.user.full_name,
                    "phone": t.user.phone,
                    "tx_type": t.tx_type,
                    "amount": str(t.amount),
                    "balance_after": str(t.balance_after) if t.balance_after is not None else None,
                    "reference": t.reference,
                    "status": t.status,
                    "created_at": t.created_at.isoformat(),
                }
                for t in qs[: _limit(request, 300)]
            ]
        )


# --------------------------------------------------------------------------- support / reviews
class AdminTicketListView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = SupportTicket.objects.select_related("user", "order").prefetch_related("messages__sender").order_by(
            "-created_at"
        )
        if request.query_params.get("status"):
            qs = qs.filter(status=request.query_params["status"])
        return success_response([_ticket(t) for t in qs[: _limit(request)]])


def _ticket(t):
    return {
        "id": str(t.id),
        "subject": t.subject,
        "description": t.description,
        "status": t.status,
        "priority": t.priority,
        "user": t.user.full_name,
        "phone": t.user.phone,
        "role": t.user.role_code,
        "order_number": t.order.order_number if t.order_id else None,
        "created_at": t.created_at.isoformat(),
        "messages": [
            {
                "id": str(m.id),
                "sender": m.sender.full_name,
                "is_staff": m.sender.role_code == "super_admin",
                "message": m.message,
                "created_at": m.created_at.isoformat(),
            }
            for m in t.messages.all().order_by("created_at")
        ],
    }


class AdminTicketDetailView(AdminPermissionMixin, APIView):
    def patch(self, request, ticket_id):
        ticket = SupportTicket.objects.filter(id=ticket_id).first()
        if not ticket:
            return _error("Not found", status.HTTP_404_NOT_FOUND)
        for field in ("status", "priority"):
            if request.data.get(field):
                setattr(ticket, field, request.data[field])
        ticket.assigned_to = request.user
        ticket.save()
        reply = (request.data.get("reply") or "").strip()
        if reply:
            TicketMessage.objects.create(ticket=ticket, sender=request.user, message=reply)
            from apps.notifications.services import NotificationService

            NotificationService.notify_user(
                ticket.user,
                title="Support replied",
                body=reply[:140],
                data={"ticket_id": str(ticket.id), "type": "support"},
                audience="customer",
            )
        return success_response(_ticket(ticket))


class AdminReviewListView(AdminPermissionMixin, APIView):
    def get(self, request):
        rest = RestaurantReview.objects.select_related("restaurant", "customer__user", "order").order_by("-created_at")
        drv = DriverReview.objects.select_related("driver__user", "customer__user", "order").order_by("-created_at")
        limit = _limit(request, 100)
        data = [
            {
                "id": str(r.id),
                "kind": "restaurant",
                "target": r.restaurant.name,
                "customer": r.customer.user.full_name,
                "rating": r.rating,
                "comment": r.comment,
                "order_number": r.order.order_number,
                "created_at": r.created_at.isoformat(),
            }
            for r in rest[:limit]
        ] + [
            {
                "id": str(r.id),
                "kind": "driver",
                "target": r.driver.user.full_name,
                "customer": r.customer.user.full_name,
                "rating": r.rating,
                "comment": r.comment,
                "order_number": r.order.order_number,
                "created_at": r.created_at.isoformat(),
            }
            for r in drv[:limit]
        ]
        data.sort(key=lambda r: r["created_at"], reverse=True)
        return success_response(data[:limit])


class AdminReviewDeleteView(AdminPermissionMixin, APIView):
    def delete(self, request, kind, review_id):
        model = {"restaurant": RestaurantReview, "driver": DriverReview}.get(kind)
        review = model.objects.filter(id=review_id).first() if model else None
        if not review:
            return _error("Not found", status.HTTP_404_NOT_FOUND)
        review.delete()
        return success_response({"deleted": True})


class AdminAuditLogView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = AuditLog.objects.select_related("actor").order_by("-created_at")[: _limit(request, 200)]
        return success_response(
            [
                {
                    "id": str(a.id),
                    "actor": a.actor.full_name if a.actor_id else "system",
                    "action": a.action,
                    "resource_type": a.resource_type,
                    "resource_id": a.resource_id,
                    "ip_address": a.ip_address,
                    "created_at": a.created_at.isoformat(),
                }
                for a in qs
            ]
        )
