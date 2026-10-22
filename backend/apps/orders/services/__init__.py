import secrets
from decimal import Decimal

from django.db import transaction
from django.db.models import F
from django.utils import timezone

from apps.cart.models import Cart
from apps.cart.services import CartPricingService
from apps.notifications.services import NotificationService
from apps.orders.models import Order, OrderItem, OrderStatusHistory
from apps.payments.models import Payment
from apps.restaurants.models import Coupon


class OrderService:
    @staticmethod
    def _order_number() -> str:
        return f"KOKO{timezone.now().strftime('%y%m%d')}{secrets.token_hex(3).upper()}"

    @staticmethod
    @transaction.atomic
    def place_order(*, customer, payment_method, scheduled_for=None, customer_lat=None, customer_lng=None):
        cart = Cart.objects.select_related("restaurant").prefetch_related("items__food").get(customer=customer)
        if not cart.items.exists():
            raise ValueError("Cart is empty")
        if not cart.restaurant_id:
            raise ValueError("Restaurant required")
        if not cart.restaurant.is_open:
            raise ValueError("Restaurant is closed")

        pricing = CartPricingService.totals(cart, customer_lat=customer_lat, customer_lng=customer_lng)
        address = customer.addresses.filter(is_default=True).first()
        if not address:
            address = customer.addresses.first()
        if not address:
            raise ValueError("Delivery address required")

        order = Order.objects.create(
            order_number=OrderService._order_number(),
            customer=customer,
            restaurant=cart.restaurant,
            status=Order.Status.PENDING,
            delivery_address=address.address_line,
            delivery_latitude=customer_lat or address.latitude,
            delivery_longitude=customer_lng or address.longitude,
            subtotal=pricing["subtotal"],
            discount_amount=pricing["discount_amount"],
            delivery_fee=pricing["delivery_fee"],
            tax_amount=pricing["tax_amount"],
            service_fee=pricing["service_fee"],
            total_amount=pricing["total_amount"],
            coupon_code=cart.coupon_code,
            notes=cart.notes,
            scheduled_for=scheduled_for,
        )
        for item in cart.items.all():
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
                item.food.stock = max(0, item.food.stock - item.quantity)
                item.food.save(update_fields=["stock", "updated_at"])

        if cart.coupon_code:
            Coupon.objects.filter(code__iexact=cart.coupon_code).update(used_count=F("used_count") + 1)

        OrderStatusHistory.objects.create(order=order, status=Order.Status.PENDING, note="Order placed")
        payment = Payment.objects.create(
            order=order,
            method=payment_method,
            amount=order.total_amount,
            status=Payment.Status.PENDING,
        )
        restaurant_owner = order.restaurant.owner
        cart.items.all().delete()
        cart.coupon_code = ""
        cart.restaurant = None
        cart.save(update_fields=["coupon_code", "restaurant", "updated_at"])

        NotificationService.notify_user(
            restaurant_owner,
            title="New Order",
            body=f"New order {order.order_number}",
            data={"order_id": str(order.id), "type": "new_order"},
            audience="business",
        )
        return order, payment

    # Restaurant-owned transitions only. Delivered/picked_up are driver/system.
    BUSINESS_TRANSITIONS = {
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
    @transaction.atomic
    def update_status(
        order: Order,
        status: str,
        *,
        user=None,
        note="",
        enforce_business=False,
        enforce_driver=False,
        delivery_pin="",
    ):
        if enforce_business:
            OrderService.assert_business_transition(order, status, note=note)
        if enforce_driver:
            OrderService.assert_driver_transition(order, status)
            if status == Order.Status.DELIVERED and order.delivery_pin:
                if (delivery_pin or "").strip() != order.delivery_pin:
                    raise ValueError("Invalid delivery PIN")

        order.status = status
        now = timezone.now()
        updates = ["status", "updated_at"]
        if status == Order.Status.ACCEPTED:
            order.accepted_at = now
            updates.append("accepted_at")
        elif status == Order.Status.PREPARING:
            pass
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
            updates.append("cancelled_at")
            if note:
                order.cancellation_reason = note
                updates.append("cancellation_reason")
                order.failed_delivery_reason = note
                updates.append("failed_delivery_reason")
        order.save(update_fields=updates)
        OrderStatusHistory.objects.create(order=order, status=status, note=note, changed_by=user)
        NotificationService.notify_order_status(order)
        return order

