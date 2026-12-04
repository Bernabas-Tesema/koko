"""Discounts, coupons and gifts.

Pricing rules (all computed on the server; the app only displays them):

1. **Automatic deals** (Promotion with a discount) and **coupon codes** compete per
   component: the bigger food discount wins and the bigger delivery discount wins
   ("best deal wins", they never stack on the same component).
2. A **gift** the customer picked always stacks on top: % / fixed off the food after
   other discounts, free delivery, a free dish, or ETB credit applied last.
3. Tax is charged on food after discounts. Totals never go below zero.
4. Delivery discounts and gifts are paid by KOKO, so couriers keep their full fee.
   Restaurant-funded deals and coupons reduce the restaurant's payout.
"""

from __future__ import annotations

import logging
from dataclasses import dataclass, field
from datetime import timedelta
from decimal import Decimal

from django.conf import settings
from django.db import transaction
from django.db.models import F
from django.utils import timezone

from apps.common.i18n import t_user
from apps.restaurants.models import Coupon, Promotion
from apps.rewards.models import CouponRedemption, CustomerGift, Gift

logger = logging.getLogger(__name__)
ZERO = Decimal("0")


def _q(v) -> Decimal:
    return Decimal(v).quantize(Decimal("0.01"))


def _pct(base: Decimal, pct: Decimal, cap: Decimal | None) -> Decimal:
    v = _q(base * pct / Decimal("100"))
    return min(v, cap) if cap is not None else v


@dataclass
class _Line:
    type: str
    label: str
    amount: Decimal
    component: str  # food | delivery | credit | item
    funded_by: str = "platform"
    ref: str = ""
    label_am: str = ""

    def as_dict(self):
        return {
            "type": self.type,
            "label": self.label,
            "label_am": self.label_am or self.label,
            "amount": str(self.amount),
            "component": self.component,
            "funded_by": self.funded_by,
            "ref": self.ref,
        }


@dataclass
class Pricing:
    subtotal: Decimal = ZERO
    delivery_fee: Decimal = ZERO
    food_discount: Decimal = ZERO
    delivery_discount: Decimal = ZERO
    credit_used: Decimal = ZERO
    restaurant_funded: Decimal = ZERO
    tax: Decimal = ZERO
    service_fee: Decimal = ZERO
    total: Decimal = ZERO
    item_count: int = 0
    lines: list[_Line] = field(default_factory=list)
    coupon: Coupon | None = None
    coupon_error: str = ""
    promotion: Promotion | None = None
    gift: CustomerGift | None = None
    gift_error: str = ""
    free_item: object | None = None

    @property
    def savings(self) -> Decimal:
        return self.food_discount + self.delivery_discount + self.credit_used

    def as_dict(self) -> dict:
        return {
            "subtotal": self.subtotal,
            "discount_amount": self.savings,
            "food_discount": self.food_discount,
            "delivery_fee": self.delivery_fee,
            "delivery_discount": self.delivery_discount,
            "delivery_fee_after_discount": self.delivery_fee - self.delivery_discount,
            "credit_used": self.credit_used,
            "tax_amount": self.tax,
            "service_fee": self.service_fee,
            "total_amount": self.total,
            "item_count": self.item_count,
            "restaurant_funded_discount": self.restaurant_funded,
            "discounts": [line.as_dict() for line in self.lines],
            "coupon_code": self.coupon.code if self.coupon else "",
            "coupon_error": self.coupon_error,
            "promotion": (
                {"id": str(self.promotion.id), "title": self.promotion.title, "title_am": self.promotion.title_am}
                if self.promotion
                else None
            ),
            "gift_id": str(self.gift.id) if self.gift else None,
            "gift_error": self.gift_error,
            "free_item": (
                {"food_id": str(self.free_item.id), "name": self.free_item.name, "value": str(self.free_item.effective_price)}
                if self.free_item
                else None
            ),
        }


class DiscountEngine:
    # ------------------------------------------------------------- deals
    @staticmethod
    def live_promotions(restaurant=None, now=None):
        now = now or timezone.localtime()
        qs = Promotion.objects.filter(is_active=True, starts_at__lte=now, ends_at__gte=now).exclude(
            discount_type=Promotion.DiscountType.NONE
        )
        if restaurant is not None:
            qs = qs.filter(restaurant__isnull=True) | qs.filter(restaurant=restaurant)
        out = []
        for p in qs:
            if p.days_of_week and now.weekday() not in [int(d) for d in p.days_of_week]:
                continue
            if p.start_time and p.end_time:
                t = now.time()
                inside = p.start_time <= t <= p.end_time if p.start_time <= p.end_time else (t >= p.start_time or t <= p.end_time)
                if not inside:
                    continue
            out.append(p)
        return out

    @staticmethod
    def _deal_value(kind, value, cap, min_order, subtotal, delivery_fee):
        """(food_discount, delivery_discount) for a percent / fixed / free-delivery deal."""
        if subtotal < (min_order or ZERO):
            return ZERO, ZERO
        if kind == "percent":
            return min(_pct(subtotal, value, cap), subtotal), ZERO
        if kind == "fixed":
            return min(_q(value), subtotal), ZERO
        if kind == "free_delivery":
            return ZERO, delivery_fee
        return ZERO, ZERO

    # ----------------------------------------------------------- coupons
    @staticmethod
    def validate_coupon(code, *, customer=None, restaurant=None, subtotal=ZERO) -> Coupon:
        from apps.orders.models import Order

        now = timezone.now()
        coupon = Coupon.objects.filter(code__iexact=(code or "").strip(), is_active=True).first()
        if not coupon:
            raise ValueError("Invalid coupon")
        if coupon.starts_at > now or coupon.ends_at < now:
            raise ValueError("Coupon not active")
        if coupon.restaurant_id and restaurant and coupon.restaurant_id != restaurant.id:
            raise ValueError("Coupon not valid for this restaurant")
        if coupon.usage_limit is not None and coupon.used_count >= coupon.usage_limit:
            raise ValueError("Coupon usage limit reached")
        if subtotal < coupon.min_order_amount:
            raise ValueError(f"Order at least {coupon.min_order_amount:.0f} ETB to use this coupon")
        if customer is not None:
            if coupon.per_customer_limit:
                used = CouponRedemption.objects.filter(coupon=coupon, customer=customer).count()
                if used >= coupon.per_customer_limit:
                    raise ValueError("You have already used this coupon")
            if coupon.first_order_only and Order.objects.filter(customer=customer).exclude(
                status__in=[Order.Status.CANCELLED, Order.Status.REJECTED]
            ).exists():
                raise ValueError("This coupon is for your first order only")
        return coupon

    # ------------------------------------------------------------- gifts
    @staticmethod
    def check_gift(cg: CustomerGift, *, customer, restaurant, subtotal) -> None:
        if cg is None or cg.customer_id != getattr(customer, "id", None):
            raise ValueError("Gift not found")
        if not cg.is_usable:
            raise ValueError("This gift is no longer available")
        g = cg.gift
        if g.restaurant_id and restaurant and g.restaurant_id != restaurant.id:
            raise ValueError(f"This gift is only valid at {g.restaurant.name}")
        if g.kind == Gift.Kind.FREE_ITEM:
            if not g.food or g.food.is_deleted or not g.food.is_available:
                raise ValueError("The free dish is not available right now")
            if restaurant and g.food.restaurant_id != restaurant.id:
                raise ValueError(f"Order from {g.food.restaurant.name} to get this free dish")
        if subtotal < g.min_order_amount:
            raise ValueError(f"Order at least {g.min_order_amount:.0f} ETB to use this gift")

    # ------------------------------------------------------------- price
    @staticmethod
    def price(cart, *, customer_lat=None, customer_lng=None, strict=False) -> Pricing:
        """Price a cart. With ``strict`` an invalid coupon/gift raises instead of being skipped."""
        from apps.cart.services import DeliveryFeeCalculator

        p = Pricing()
        items = list(cart.items.select_related("food"))
        p.subtotal = _q(sum((i.unit_price * i.quantity for i in items), ZERO))
        p.item_count = sum(i.quantity for i in items)
        restaurant = cart.restaurant if cart.restaurant_id else None
        customer = getattr(cart, "customer", None)
        if restaurant:
            p.delivery_fee = _q(
                DeliveryFeeCalculator.calculate(restaurant=restaurant, customer_lat=customer_lat, customer_lng=customer_lng)
            )

        # 1) best automatic deal
        best = None  # (total, food, delivery, promo)
        if restaurant and items:
            for promo in DiscountEngine.live_promotions(restaurant):
                f, d = DiscountEngine._deal_value(
                    promo.discount_type, promo.discount_value, promo.max_discount, promo.min_order_amount, p.subtotal, p.delivery_fee
                )
                if f + d > 0 and (best is None or f + d > best[0]):
                    best = (f + d, f, d, promo)

        # 2) coupon
        coupon_vals = (ZERO, ZERO)
        if cart.coupon_code and restaurant:
            try:
                p.coupon = DiscountEngine.validate_coupon(
                    cart.coupon_code, customer=customer, restaurant=restaurant, subtotal=p.subtotal
                )
                c = p.coupon
                coupon_vals = DiscountEngine._deal_value(
                    c.discount_type, c.discount_value, c.max_discount, c.min_order_amount, p.subtotal, p.delivery_fee
                )
            except ValueError as exc:
                if strict:
                    raise
                p.coupon_error = str(exc)

        promo_food, promo_del = (best[1], best[2]) if best else (ZERO, ZERO)
        if best:
            p.promotion = best[3]
        coupon_food, coupon_del = coupon_vals

        def add(kind, label, label_am, amount, component, funded, ref):
            if amount > 0:
                p.lines.append(_Line(kind, label, _q(amount), component, funded, ref, label_am))

        # food component: best wins
        if coupon_food > promo_food:
            add("coupon", f"Coupon {p.coupon.code}", f"ኩፖን {p.coupon.code}", coupon_food, "food", p.coupon.funded_by, str(p.coupon.id))
            p.food_discount += coupon_food
            if p.coupon.funded_by == "restaurant":
                p.restaurant_funded += coupon_food
        elif promo_food > 0:
            pr = p.promotion
            add("promotion", pr.title, pr.title_am, promo_food, "food", pr.funded_by, str(pr.id))
            p.food_discount += promo_food
            if pr.funded_by == "restaurant":
                p.restaurant_funded += promo_food
        # delivery component: best wins (always platform-funded)
        if coupon_del > promo_del:
            add("coupon", f"Free delivery ({p.coupon.code})", f"ነፃ ማድረስ ({p.coupon.code})", coupon_del, "delivery", "platform", str(p.coupon.id))
            p.delivery_discount += coupon_del
        elif promo_del > 0:
            pr = p.promotion
            add("promotion", pr.title, pr.title_am, promo_del, "delivery", "platform", str(pr.id))
            p.delivery_discount += promo_del
        if p.coupon and coupon_food <= promo_food and coupon_del <= promo_del and (coupon_food or coupon_del):
            p.coupon_error = "A better deal is already applied to this order"

        # 3) gift
        cg = cart.gift if getattr(cart, "gift_id", None) else None
        if cg is not None and restaurant:
            try:
                DiscountEngine.check_gift(cg, customer=customer, restaurant=restaurant, subtotal=p.subtotal)
                p.gift = cg
            except ValueError as exc:
                if strict:
                    raise
                p.gift_error = str(exc)
        food_after = p.subtotal - p.food_discount
        if p.gift:
            g = p.gift.gift
            title, title_am, ref = g.title, g.title_am or g.title, str(p.gift.id)
            if g.kind == Gift.Kind.PERCENT_OFF:
                v = min(_pct(food_after, g.value, g.max_discount), food_after)
                add("gift", title, title_am, v, "food", "platform", ref)
                p.food_discount += v
            elif g.kind == Gift.Kind.FIXED_OFF:
                v = min(_q(g.value), food_after)
                add("gift", title, title_am, v, "food", "platform", ref)
                p.food_discount += v
            elif g.kind == Gift.Kind.FREE_DELIVERY:
                v = p.delivery_fee - p.delivery_discount
                add("gift", title, title_am, v, "delivery", "platform", ref)
                p.delivery_discount += v
            elif g.kind == Gift.Kind.FREE_ITEM:
                p.free_item = g.food
                add("gift", f"{title}: {g.food.name}", f"{title_am}: {g.food.name}", g.food.effective_price, "item", "platform", ref)

        food_after = max(p.subtotal - p.food_discount, ZERO)
        p.tax = _q(food_after * Decimal(str(settings.TAX_RATE)))
        p.service_fee = _q(Decimal(str(settings.SERVICE_FEE))) if items else ZERO
        before_credit = food_after + (p.delivery_fee - p.delivery_discount) + p.tax + p.service_fee
        if p.gift and p.gift.gift.kind == Gift.Kind.CREDIT:
            v = min(p.gift.remaining_value, before_credit)
            g = p.gift.gift
            add("gift", g.title, g.title_am or g.title, v, "credit", "platform", str(p.gift.id))
            p.credit_used = _q(v)
        p.total = max(_q(before_credit - p.credit_used), ZERO)
        return p


class RewardService:
    # ----------------------------------------------------------- granting
    @staticmethod
    @transaction.atomic
    def grant(gift: Gift, customers, *, granted_by=None, note="", notify=True) -> list[CustomerGift]:
        gift = Gift.objects.select_for_update().get(pk=gift.pk)
        if not gift.is_active:
            raise ValueError("This gift campaign is not active")
        now = timezone.now()
        expires = now + timedelta(days=gift.valid_days or 30)
        if gift.ends_at and gift.ends_at < expires and gift.trigger == Gift.Trigger.MANUAL:
            expires = max(gift.ends_at, now + timedelta(days=1))
        created = []
        for customer in customers:
            if gift.max_grants is not None and gift.granted_count + len(created) >= gift.max_grants:
                break
            created.append(
                CustomerGift(
                    gift=gift,
                    customer=customer,
                    remaining_value=gift.value if gift.kind == Gift.Kind.CREDIT else ZERO,
                    expires_at=expires,
                    granted_by=granted_by,
                    note=note,
                )
            )
        CustomerGift.objects.bulk_create(created)
        Gift.objects.filter(pk=gift.pk).update(granted_count=F("granted_count") + len(created))
        if notify and created:
            ids = [c.id for c in created]
            transaction.on_commit(lambda: RewardService._notify(ids))
        return created

    @staticmethod
    def _notify(ids):
        from apps.authentication.services.sms import send_sms
        from apps.notifications.services import NotificationService

        for cg in CustomerGift.objects.filter(id__in=ids).select_related("gift", "customer__user"):
            user = cg.customer.user
            am = getattr(user, "language", "en") == "am"
            title = (cg.gift.title_am if am and cg.gift.title_am else cg.gift.title)
            expires = timezone.localtime(cg.expires_at).strftime("%d/%m/%Y") if cg.expires_at else "-"
            try:
                NotificationService.notify_key(
                    user, "gift.received", data={"type": "gift", "gift_id": str(cg.id)}, title=title, expires=expires
                )
                if cg.gift.send_sms:
                    send_sms(user.phone, t_user(user, "sms.gift_received", title=title, expires=expires))
            except Exception:  # never break granting because a push/SMS failed
                logger.exception("Gift notification failed for %s", cg.id)

    @staticmethod
    def grant_by_trigger(trigger: str, customer, **kwargs):
        out = []
        for gift in Gift.objects.filter(trigger=trigger, is_active=True):
            if gift.is_live:
                out += RewardService.grant(gift, [customer], note=kwargs.get("note", trigger))
        return out

    # ---------------------------------------------------- order lifecycle
    @staticmethod
    def commit(order, pricing: Pricing, customer):
        """Record what an order consumed (called inside the place-order transaction)."""
        from apps.orders.models import OrderItem

        if pricing.coupon and any(line.type == "coupon" for line in pricing.lines):
            CouponRedemption.objects.create(
                coupon=pricing.coupon,
                customer=customer,
                order=order,
                amount=sum((line.amount for line in pricing.lines if line.type == "coupon"), ZERO),
            )
            Coupon.objects.filter(pk=pricing.coupon.pk).update(used_count=F("used_count") + 1)
        cg = pricing.gift
        if cg:
            cg = CustomerGift.objects.select_for_update().get(pk=cg.pk)
            if cg.gift.kind == Gift.Kind.CREDIT:
                cg.remaining_value = _q(cg.remaining_value - pricing.credit_used)
                cg.used_value = _q(cg.used_value + pricing.credit_used)
                if cg.remaining_value <= 0:
                    cg.status = CustomerGift.Status.USED
                    cg.used_at = timezone.now()
            else:
                cg.status = CustomerGift.Status.RESERVED
                cg.used_value = sum((line.amount for line in pricing.lines if line.type == "gift"), ZERO)
            cg.order = order
            cg.save()
            if pricing.free_item is not None:
                food = pricing.free_item
                OrderItem.objects.create(
                    order=order,
                    food=food,
                    food_name=f"{food.name} (gift)",
                    unit_price=ZERO,
                    quantity=1,
                    customizations={"gift": True, "customer_gift": str(cg.id)},
                    line_total=ZERO,
                )
                if food.stock is not None:
                    type(food).objects.filter(pk=food.pk, stock__gt=0).update(stock=F("stock") - 1)

    @staticmethod
    def release(order):
        """Give back the coupon use and gift when an order is cancelled or rejected."""
        CouponRedemption.objects.filter(order=order).delete()
        if order.coupon_code:
            Coupon.objects.filter(code__iexact=order.coupon_code, used_count__gt=0).update(used_count=F("used_count") - 1)
        for line in order.discount_breakdown or []:
            if line.get("type") != "gift" or not line.get("ref"):
                continue
            cg = CustomerGift.objects.select_for_update().filter(pk=line["ref"]).select_related("gift").first()
            if not cg:
                continue
            if cg.gift.kind == Gift.Kind.CREDIT:
                cg.remaining_value = _q(cg.remaining_value + Decimal(line.get("amount") or "0"))
                cg.used_value = max(_q(cg.used_value - Decimal(line.get("amount") or "0")), ZERO)
            if cg.status in (CustomerGift.Status.RESERVED, CustomerGift.Status.USED):
                expired = cg.expires_at and cg.expires_at < timezone.now()
                cg.status = CustomerGift.Status.EXPIRED if expired else CustomerGift.Status.AVAILABLE
                cg.used_at = None
            cg.order = None
            cg.save()

    @staticmethod
    def on_delivered(order):
        from apps.orders.models import Order

        CustomerGift.objects.filter(order=order, status=CustomerGift.Status.RESERVED).update(
            status=CustomerGift.Status.USED, used_at=timezone.now()
        )
        customer = order.customer
        delivered = Order.objects.filter(customer=customer, status=Order.Status.DELIVERED).count()
        # Loyalty: every N-th delivered order earns a gift.
        for gift in Gift.objects.filter(trigger=Gift.Trigger.MILESTONE, is_active=True):
            n = gift.milestone_every or 0
            if n and delivered % n == 0 and gift.is_live:
                RewardService.grant(gift, [customer], note=f"{delivered} orders")
        # Referral: a friend's first delivered order rewards the person who invited them.
        referrer = getattr(customer.user, "referred_by", None)
        if delivered == 1 and referrer is not None and hasattr(referrer, "customer_profile"):
            for gift in Gift.objects.filter(trigger=Gift.Trigger.REFERRAL, is_active=True):
                if gift.is_live:
                    RewardService.grant(gift, [referrer.customer_profile], note=f"Referral: {customer.user.full_name}")

    @staticmethod
    def expire_old(customer=None) -> int:
        qs = CustomerGift.objects.filter(status=CustomerGift.Status.AVAILABLE, expires_at__lt=timezone.now())
        if customer is not None:
            qs = qs.filter(customer=customer)
        return qs.update(status=CustomerGift.Status.EXPIRED)
