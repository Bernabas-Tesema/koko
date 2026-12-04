import logging
import secrets
from decimal import Decimal

from django.conf import settings
from django.db import transaction
from django.db.models import F
from django.utils import timezone

from apps.authentication.services.sms import send_sms
from apps.cart.models import Cart
from apps.cart.services import CartPricingService
from apps.common.i18n import t_user
from apps.notifications.services import NotificationService
from apps.orders.models import Order, OrderItem, OrderStatusHistory
from apps.payments.models import Payment

logger = logging.getLogger(__name__)

ACTIVE_STATUSES = (
    Order.Status.AWAITING_PAYMENT,
    Order.Status.PENDING,
    Order.Status.ACCEPTED,
    Order.Status.PREPARING,
    Order.Status.READY,
    Order.Status.DRIVER_ASSIGNED,
    Order.Status.DRIVER_ACCEPTED,
    Order.Status.ARRIVED_AT_RESTAURANT,
    Order.Status.PICKED_UP,
    Order.Status.ON_THE_WAY,
    Order.Status.ARRIVED_AT_CUSTOMER,
)
TERMINAL_STATUSES = (
    Order.Status.DELIVERED,
    Order.Status.CANCELLED,
    Order.Status.REJECTED,
    Order.Status.REFUNDED,
)
CUSTOMER_CANCELLABLE = (Order.Status.AWAITING_PAYMENT, Order.Status.PENDING, Order.Status.ACCEPTED)


def _q(value) -> Decimal:
    return Decimal(value).quantize(Decimal("0.01"))


class OrderService:
    @staticmethod
    def _order_number() -> str:
        # e.g. KK-241204-7F3A2C  — short enough to read out over the phone / SMS.
        for _ in range(5):
            number = f"KK{timezone.localtime().strftime('%y%m%d')}{secrets.token_hex(3).upper()}"
            if not Order.all_objects.filter(order_number=number).exists():
                return number
        return f"KK{timezone.now().strftime('%y%m%d%H%M%S')}{secrets.token_hex(2).upper()}"

    @staticmethod
    def _delivery_pin() -> str:
        return f"{secrets.randbelow(10000):04d}"

    # ------------------------------------------------------------------ checkout
    @staticmethod
    def validate_cart(cart, *, customer) -> None:
        """Business rules checked before an order is created."""
        if not cart.items.exists():
            raise ValueError("Cart is empty")
        restaurant = cart.restaurant
        if restaurant is None:
            raise ValueError("Restaurant required")
        if not restaurant.is_active:
            raise ValueError("This restaurant is not available right now")
        profile = restaurant.business_profile
        if profile is not None and profile.approval_status != "approved":
            raise ValueError("This restaurant is not accepting orders yet")
        if not restaurant.is_open:
            raise ValueError("Restaurant is closed")

        for item in cart.items.select_related("food"):
            food = item.food
            if food.is_deleted or not food.is_available or food.restaurant_id != restaurant.id:
                raise ValueError(f"{food.name} is no longer available")
            if food.stock is not None and food.stock < item.quantity:
                raise ValueError(f"Only {food.stock} × {food.name} left")

        subtotal = sum((i.unit_price * i.quantity for i in cart.items.all()), Decimal("0"))
        if restaurant.min_order_amount and subtotal < restaurant.min_order_amount:
            raise ValueError(f"Minimum order at {restaurant.name} is {restaurant.min_order_amount} ETB")

        active = Order.objects.filter(customer=customer, status__in=ACTIVE_STATUSES).count()
        if active >= settings.MAX_ACTIVE_ORDERS_PER_CUSTOMER:
            raise ValueError("You have too many active orders. Please wait for one to finish.")

    @staticmethod
    @transaction.atomic
    def place_order(
        *,
        customer,
        payment_method,
        scheduled_for=None,
        customer_lat=None,
        customer_lng=None,
        address_id=None,
    ):
        cart = (
            Cart.objects.select_for_update()
            .select_related("restaurant", "restaurant__business_profile")
            .get(customer=customer)
        )
        OrderService.validate_cart(cart, customer=customer)
        if scheduled_for and scheduled_for <= timezone.now():
            raise ValueError("Scheduled time must be in the future")

        address = None
        if address_id:
            address = customer.addresses.filter(id=address_id).first()
        if address is None:
            address = customer.addresses.filter(is_default=True).first() or customer.addresses.first()
        if not address:
            raise ValueError("Delivery address required")
        lat = customer_lat if customer_lat is not None else address.latitude
        lng = customer_lng if customer_lng is not None else address.longitude

        from apps.rewards.services import DiscountEngine, RewardService

        # strict: a coupon/gift that stopped being valid must not silently change the price.
        priced = DiscountEngine.price(cart, customer_lat=lat, customer_lng=lng, strict=True)
        pricing = priced.as_dict()
        online = payment_method != Payment.Method.COD and pricing["total_amount"] > 0
        if payment_method != Payment.Method.COD and not online:
            payment_method = Payment.Method.COD  # fully covered by gifts: nothing to pay online

        order = Order.objects.create(
            order_number=OrderService._order_number(),
            customer=customer,
            restaurant=cart.restaurant,
            status=Order.Status.AWAITING_PAYMENT if online else Order.Status.PENDING,
            delivery_address=address.address_line
            + (f" ({address.landmark})" if getattr(address, "landmark", "") else ""),
            delivery_latitude=lat,
            delivery_longitude=lng,
            subtotal=pricing["subtotal"],
            discount_amount=pricing["discount_amount"],
            delivery_fee=pricing["delivery_fee"],
            tax_amount=pricing["tax_amount"],
            service_fee=pricing["service_fee"],
            total_amount=pricing["total_amount"],
            coupon_code=pricing["coupon_code"],
            food_discount=pricing["food_discount"],
            delivery_discount=pricing["delivery_discount"],
            credit_used=pricing["credit_used"],
            restaurant_funded_discount=pricing["restaurant_funded_discount"],
            discount_breakdown=pricing["discounts"],
            notes=cart.notes,
            scheduled_for=scheduled_for,
            delivery_pin=OrderService._delivery_pin(),
        )
        for item in cart.items.select_related("food"):
            OrderItem.objects.create(
                order=order,
                food=item.food,
                food_name=item.food.name,
                unit_price=item.unit_price,
                quantity=item.quantity,
                customizations=item.customizations,
                line_total=item.unit_price * item.quantity,
            )
            if item.food.stock is not None:
                type(item.food).objects.filter(pk=item.food.pk).update(
                    stock=F("stock") - item.quantity
                )

        RewardService.commit(order, priced, customer)

        OrderStatusHistory.objects.create(
            order=order,
            status=order.status,
            note="Order placed — waiting for payment" if online else "Order placed (cash on delivery)",
            changed_by=customer.user,
        )
        payment = Payment.objects.create(
            order=order,
            method=payment_method,
            amount=order.total_amount,
            status=Payment.Status.PENDING,
        )
        cart.items.all().delete()
        cart.coupon_code = ""
        cart.gift = None
        cart.notes = ""
        cart.restaurant = None
        cart.save(update_fields=["coupon_code", "gift", "notes", "restaurant", "updated_at"])

        if not online:
            transaction.on_commit(lambda: OrderService.on_confirmed(order.pk))
        return order, payment

    # ------------------------------------------------------------------ confirmation
    @staticmethod
    def confirm_order(order: Order, *, note="Payment received"):
        """AWAITING_PAYMENT → PENDING (the restaurant now sees the order)."""
        with transaction.atomic():
            order = Order.objects.select_for_update().get(pk=order.pk)
            if order.status != Order.Status.AWAITING_PAYMENT:
                return order
            order.status = Order.Status.PENDING
            order.save(update_fields=["status", "updated_at"])
            OrderStatusHistory.objects.create(order=order, status=order.status, note=note)
            transaction.on_commit(lambda: OrderService.on_confirmed(order.pk))
        return order

    @staticmethod
    def on_confirmed(order_id):
        """Order reached the restaurant: alert restaurant, SMS the order number to the customer."""
        order = (
            Order.objects.select_related("restaurant__owner", "customer__user", "payment")
            .filter(pk=order_id)
            .first()
        )
        if not order or order.confirmed_at:
            return
        Order.objects.filter(pk=order.pk).update(confirmed_at=timezone.now())
        customer = order.customer.user
        owner = order.restaurant.owner
        items = sum(i.quantity for i in order.items.all())
        method = getattr(getattr(order, "payment", None), "method", "cod")
        common = {
            "order_number": order.order_number,
            "total": f"{order.total_amount:.2f}",
            "restaurant": order.restaurant.name,
            "pin": order.delivery_pin or "-",
        }
        NotificationService.notify_key(
            customer,
            "order.confirmed",
            data={"order_id": str(order.id), "type": "order_confirmed"},
            **common,
        )
        send_sms(
            customer.phone,
            t_user(customer, "sms.order_confirmed", method=t_user(customer, f"method.{method}"), **common),
        )
        NotificationService.notify_key(
            owner,
            "business.new_order",
            data={"order_id": str(order.id), "type": "new_order"},
            audience="business",
            items=items,
            minutes=settings.RESTAURANT_ACCEPT_TIMEOUT_MINUTES,
            **common,
        )
        restaurant_phone = order.restaurant.phone or owner.phone
        send_sms(restaurant_phone, t_user(owner, "sms.business_new_order", **common))

    # ------------------------------------------------------------------ transitions
    # Restaurant-owned transitions only. Delivered/picked_up are driver/system.
    BUSINESS_TRANSITIONS = {
        Order.Status.AWAITING_PAYMENT: set(),
        Order.Status.PENDING: {Order.Status.ACCEPTED, Order.Status.REJECTED},
        Order.Status.ACCEPTED: {Order.Status.PREPARING, Order.Status.CANCELLED},
        Order.Status.PREPARING: {Order.Status.READY},
        Order.Status.READY: set(),
        Order.Status.DRIVER_ASSIGNED: set(),
        Order.Status.PICKED_UP: set(),
        Order.Status.ON_THE_WAY: set(),
        Order.Status.DELIVERED: set(),
        Order.Status.CANCELLED: set(),
        Order.Status.REJECTED: set(),
        Order.Status.REFUNDED: set(),
    }

    DRIVER_TRANSITIONS = {
        Order.Status.READY: {Order.Status.DRIVER_ASSIGNED, Order.Status.DRIVER_ACCEPTED},
        Order.Status.DRIVER_ASSIGNED: {
            Order.Status.DRIVER_ACCEPTED,
            Order.Status.READY,  # reject / unassign
            Order.Status.CANCELLED,
        },
        Order.Status.DRIVER_ACCEPTED: {
            Order.Status.ARRIVED_AT_RESTAURANT,
            Order.Status.CANCELLED,
        },
        Order.Status.ARRIVED_AT_RESTAURANT: {
            Order.Status.PICKED_UP,
            Order.Status.CANCELLED,
        },
        Order.Status.PICKED_UP: {Order.Status.ON_THE_WAY, Order.Status.CANCELLED},
        Order.Status.ON_THE_WAY: {
            Order.Status.ARRIVED_AT_CUSTOMER,
            Order.Status.DELIVERED,
            Order.Status.CANCELLED,
        },
        Order.Status.ARRIVED_AT_CUSTOMER: {
            Order.Status.DELIVERED,
            Order.Status.CANCELLED,
        },
    }

    @staticmethod
    def assert_business_transition(order: Order, status: str, *, note=""):
        allowed = OrderService.BUSINESS_TRANSITIONS.get(order.status, set())
        if status not in allowed:
            raise ValueError(
                f"Invalid status transition from '{order.status}' to '{status}'. "
                "Restaurant cannot mark delivered after driver pickup."
            )
        if status == Order.Status.REJECTED and not (note or "").strip():
            raise ValueError("Rejection reason is required")

    @staticmethod
    def assert_driver_transition(order: Order, status: str):
        allowed = OrderService.DRIVER_TRANSITIONS.get(order.status, set())
        if status not in allowed:
            raise ValueError(
                f"Invalid driver status transition from '{order.status}' to '{status}'"
            )

    @staticmethod
    def update_status(
        order: Order,
        status: str,
        *,
        user=None,
        note="",
        enforce_business=False,
        enforce_driver=False,
        delivery_pin="",
        cancelled_by="",
    ):
        with transaction.atomic():
            order = Order.objects.select_for_update().select_related(
                "restaurant", "customer__user", "driver__user"
            ).get(pk=order.pk)
            if enforce_business:
                OrderService.assert_business_transition(order, status, note=note)
            if enforce_driver:
                OrderService.assert_driver_transition(order, status)
                if status == Order.Status.DELIVERED and order.delivery_pin:
                    if (delivery_pin or "").strip() != order.delivery_pin:
                        raise ValueError("Invalid delivery PIN")
            if order.status in TERMINAL_STATUSES and status != order.status:
                raise ValueError(f"Order is already {order.status}")

            previous = order.status
            order.status = status
            now = timezone.now()
            updates = ["status", "updated_at"]
            if status == Order.Status.ACCEPTED:
                order.accepted_at = now
                updates.append("accepted_at")
            elif status == Order.Status.READY:
                order.prepared_at = now
                updates.append("prepared_at")
            elif status == Order.Status.PICKED_UP:
                order.picked_up_at = now
                updates.append("picked_up_at")
            elif status == Order.Status.DELIVERED:
                order.delivered_at = now
                updates.append("delivered_at")
            elif status in (Order.Status.CANCELLED, Order.Status.REJECTED):
                order.cancelled_at = now
                order.cancelled_by = cancelled_by or OrderService._actor_role(user)
                updates += ["cancelled_at", "cancelled_by"]
                if note:
                    order.cancellation_reason = note
                    order.failed_delivery_reason = note
                    updates += ["cancellation_reason", "failed_delivery_reason"]
            order.save(update_fields=updates)
            OrderStatusHistory.objects.create(order=order, status=status, note=note, changed_by=user)

            if status in (Order.Status.CANCELLED, Order.Status.REJECTED):
                OrderService._restore_stock(order)
                from apps.rewards.services import RewardService

                RewardService.release(order)
            if status == Order.Status.DELIVERED:
                OrderService.settle(order)
                from apps.rewards.services import RewardService

                RewardService.on_delivered(order)

        # Side effects after the DB work succeeded.
        transaction.on_commit(lambda: OrderService._after_status_change(order.pk, previous))
        return order

    @staticmethod
    def _actor_role(user) -> str:
        role = getattr(user, "role_code", None) if user else None
        return {
            "customer": "customer",
            "business_owner": "restaurant",
            "delivery_driver": "driver",
            "super_admin": "admin",
        }.get(role, "system")

    @staticmethod
    def _restore_stock(order: Order):
        from apps.foods.models import FoodItem

        for item in order.items.all():
            FoodItem.objects.filter(pk=item.food_id, stock__isnull=False).update(
                stock=F("stock") + item.quantity
            )

    @staticmethod
    def _after_status_change(order_id, previous):
        from apps.payments.services import PaymentService

        order = (
            Order.objects.select_related("restaurant__owner", "customer__user", "driver__user", "payment")
            .filter(pk=order_id)
            .first()
        )
        if not order:
            return
        NotificationService.notify_order_status(order)
        customer = order.customer.user
        payment = getattr(order, "payment", None)

        if order.status in (Order.Status.CANCELLED, Order.Status.REJECTED):
            if payment is not None:
                if payment.status == Payment.Status.PAID:
                    PaymentService.refund(payment, reason=order.cancellation_reason or "Order cancelled")
                elif payment.status == Payment.Status.PENDING:
                    payment.status = Payment.Status.CANCELLED
                    payment.save(update_fields=["status", "updated_at"])
            if previous != Order.Status.AWAITING_PAYMENT:
                send_sms(
                    customer.phone,
                    t_user(
                        customer,
                        "sms.order_cancelled",
                        order_number=order.order_number,
                        reason=order.cancellation_reason or "",
                    ),
                )
        elif order.status == Order.Status.PICKED_UP and order.driver_id:
            send_sms(
                customer.phone,
                t_user(
                    customer,
                    "sms.order_on_the_way",
                    order_number=order.order_number,
                    driver=order.driver.user.full_name,
                    driver_phone=order.driver.user.phone,
                    pin=order.delivery_pin or "-",
                ),
            )
        elif order.status == Order.Status.READY and not order.driver_id:
            OrderService.broadcast_offer(order)

    @staticmethod
    def broadcast_offer(order: Order, radius_km: float = 8.0):
        """Ping online drivers close to the restaurant about a new delivery."""
        from apps.cart.services import haversine_km
        from apps.drivers.models import DriverProfile

        drivers = DriverProfile.objects.filter(
            status=DriverProfile.Status.ONLINE,
            current_latitude__isnull=False,
            current_longitude__isnull=False,
        ).select_related("user")[:200]
        for driver in drivers:
            dist = haversine_km(
                order.restaurant.latitude,
                order.restaurant.longitude,
                driver.current_latitude,
                driver.current_longitude,
            )
            if dist <= radius_km:
                NotificationService.notify_key(
                    driver.user,
                    "driver.new_offer",
                    data={"order_id": str(order.id), "type": "new_offer"},
                    audience="driver",
                    restaurant=order.restaurant.name,
                    address=order.delivery_address[:40],
                    fee=f"{order.delivery_fee:.0f}",
                )

    # ------------------------------------------------------------------ settlement
    @staticmethod
    def settle(order: Order):
        """Split money once an order is delivered.

        * Restaurant earns  food value − restaurant-funded discounts − commission.
          KOKO-funded discounts and gifts (incl. free dishes) are paid by the platform,
          so they don't reduce the restaurant's payout.
        * Driver earns      the full delivery fee, even when the customer got free delivery.
        * Cash on delivery  the driver collected ``total`` in cash, so that amount is
          debited from the driver wallet (a negative balance = cash owed to KOKO).
        """
        from apps.drivers.services import WalletService
        from apps.payments.models import Transaction

        if order.is_settled:
            return
        rate = Decimal(str(settings.PLATFORM_COMMISSION_RATE))
        gift_items = sum(
            (Decimal(line.get("amount") or "0") for line in (order.discount_breakdown or []) if line.get("component") == "item"),
            Decimal("0"),
        )
        food_total = max(order.subtotal - (order.restaurant_funded_discount or 0) + gift_items, Decimal("0"))
        commission = _q(food_total * rate)
        restaurant_payout = _q(food_total - commission)
        driver_payout = _q(order.delivery_fee or 0)

        if restaurant_payout > 0:
            WalletService.credit(
                order.restaurant.owner,
                restaurant_payout,
                reference=order.order_number,
                metadata={"order_id": str(order.id), "type": "restaurant_payout", "commission": str(commission)},
            )
        if order.driver_id and driver_payout > 0:
            WalletService.credit(
                order.driver.user,
                driver_payout,
                reference=order.order_number,
                metadata={"order_id": str(order.id), "type": "delivery_fee"},
            )
            NotificationService.notify_key(
                order.driver.user,
                "driver.earning",
                data={"order_id": str(order.id), "type": "earning"},
                audience="driver",
                amount=f"{driver_payout:.2f}",
                order_number=order.order_number,
            )

        payment = Payment.objects.filter(order=order).first()
        if payment and payment.method == Payment.Method.COD and payment.status != Payment.Status.PAID:
            payment.status = Payment.Status.PAID
            payment.paid_at = timezone.now()
            payment.receipt_number = payment.receipt_number or f"RCPT-{secrets.token_hex(4).upper()}"
            payment.save(update_fields=["status", "paid_at", "receipt_number", "updated_at"])
            if order.driver_id:
                WalletService.debit(
                    order.driver.user,
                    order.total_amount,
                    tx_type=Transaction.TxType.CASH_COLLECTED,
                    reference=order.order_number,
                    metadata={"order_id": str(order.id), "type": "cod_cash"},
                )

        Order.objects.filter(pk=order.pk).update(
            platform_commission=commission,
            restaurant_payout=restaurant_payout,
            driver_payout=driver_payout,
            is_settled=True,
        )
        if order.driver_id:
            type(order.driver).objects.filter(pk=order.driver_id).update(
                total_deliveries=F("total_deliveries") + 1
            )

    # ------------------------------------------------------------------ timers
    @staticmethod
    def expire_unpaid(older_than_minutes=None) -> int:
        from apps.payments.services import PaymentService

        minutes = older_than_minutes or settings.PAYMENT_TIMEOUT_MINUTES
        cutoff = timezone.now() - timezone.timedelta(minutes=minutes)
        expired = 0
        for order in Order.objects.filter(status=Order.Status.AWAITING_PAYMENT, created_at__lte=cutoff)[:200]:
            payment = Payment.objects.filter(order=order).first()
            if payment:
                PaymentService.verify_and_apply(payment)  # last chance: maybe it was paid
                order.refresh_from_db()
                if order.status != Order.Status.AWAITING_PAYMENT:
                    continue
            OrderService.update_status(
                order,
                Order.Status.CANCELLED,
                note=t_user(order.customer.user, "payment.expired.body", order_number=order.order_number),
                cancelled_by="system",
            )
            expired += 1
        return expired

    @staticmethod
    def auto_cancel_unaccepted(older_than_minutes=None) -> int:
        minutes = older_than_minutes or settings.RESTAURANT_ACCEPT_TIMEOUT_MINUTES
        cutoff = timezone.now() - timezone.timedelta(minutes=minutes)
        cancelled = 0
        qs = Order.objects.filter(
            status=Order.Status.PENDING,
            confirmed_at__isnull=False,
            confirmed_at__lte=cutoff,
            scheduled_for__isnull=True,
        ).select_related("customer__user")[:200]
        for order in qs:
            OrderService.update_status(
                order,
                Order.Status.CANCELLED,
                note=t_user(order.customer.user, "order.auto_cancelled.reason"),
                cancelled_by="system",
            )
            cancelled += 1
        return cancelled
