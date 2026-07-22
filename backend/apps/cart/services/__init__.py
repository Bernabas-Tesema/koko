from decimal import Decimal
from math import asin, cos, radians, sin, sqrt

from django.conf import settings
from django.utils import timezone

from apps.restaurants.models import Coupon, DeliveryFeeRule


def haversine_km(lat1, lon1, lat2, lon2) -> float:
    lat1, lon1, lat2, lon2 = map(float, (lat1, lon1, lat2, lon2))
    r = 6371
    dlat = radians(lat2 - lat1)
    dlon = radians(lon2 - lon1)
    a = sin(dlat / 2) ** 2 + cos(radians(lat1)) * cos(radians(lat2)) * sin(dlon / 2) ** 2
    return 2 * r * asin(sqrt(a))


class DeliveryFeeCalculator:
    @staticmethod
    def calculate(*, restaurant, customer_lat=None, customer_lng=None, city_name="Arba Minch") -> Decimal:
        if customer_lat is None or customer_lng is None:
            return Decimal(str(settings.DEFAULT_DELIVERY_FEE))
        distance = haversine_km(restaurant.latitude, restaurant.longitude, customer_lat, customer_lng)
        if distance > float(restaurant.delivery_radius_km):
            raise ValueError("Outside delivery radius")
        rule = (
            DeliveryFeeRule.objects.filter(
                city__name__iexact=city_name,
                is_active=True,
                min_distance_km__lte=distance,
                max_distance_km__gte=distance,
            )
            .order_by("fee")
            .first()
        )
        if rule:
            return rule.fee
        # Simple distance-based fallback
        base = Decimal(str(settings.DEFAULT_DELIVERY_FEE))
        extra = Decimal(str(max(0, distance - 2))) * Decimal("5")
        return (base + extra).quantize(Decimal("0.01"))


class CouponEngine:
    @staticmethod
    def apply(code: str, subtotal: Decimal, restaurant=None) -> tuple[Decimal, Coupon]:
        now = timezone.now()
        coupon = Coupon.objects.filter(code__iexact=code, is_active=True).first()
        if not coupon:
            raise ValueError("Invalid coupon")
        if coupon.starts_at > now or coupon.ends_at < now:
            raise ValueError("Coupon not active")
        if coupon.restaurant_id and restaurant and coupon.restaurant_id != restaurant.id:
            raise ValueError("Coupon not valid for this restaurant")
        if coupon.usage_limit is not None and coupon.used_count >= coupon.usage_limit:
            raise ValueError("Coupon usage limit reached")
        if subtotal < coupon.min_order_amount:
            raise ValueError("Order below coupon minimum")
        if coupon.discount_type == Coupon.DiscountType.PERCENT:
            discount = (subtotal * coupon.discount_value / Decimal("100")).quantize(Decimal("0.01"))
            if coupon.max_discount is not None:
                discount = min(discount, coupon.max_discount)
        else:
            discount = min(coupon.discount_value, subtotal)
        return discount, coupon


class CartPricingService:
    @staticmethod
    def totals(cart, *, customer_lat=None, customer_lng=None) -> dict:
        items = list(cart.items.select_related("food"))
        subtotal = sum((i.unit_price * i.quantity for i in items), Decimal("0"))
        discount = Decimal("0")
        if cart.coupon_code and cart.restaurant_id:
            try:
                discount, _ = CouponEngine.apply(cart.coupon_code, subtotal, cart.restaurant)
            except ValueError:
                discount = Decimal("0")
        delivery_fee = Decimal("0")
        if cart.restaurant_id:
            delivery_fee = DeliveryFeeCalculator.calculate(
                restaurant=cart.restaurant,
                customer_lat=customer_lat,
                customer_lng=customer_lng,
            )
        taxable = max(subtotal - discount, Decimal("0"))
        tax = (taxable * Decimal(str(settings.TAX_RATE))).quantize(Decimal("0.01"))
        service_fee = Decimal(str(settings.SERVICE_FEE))
        total = taxable + delivery_fee + tax + service_fee
        return {
            "subtotal": subtotal,
            "discount_amount": discount,
            "delivery_fee": delivery_fee,
            "tax_amount": tax,
            "service_fee": service_fee,
            "total_amount": total,
            "item_count": sum(i.quantity for i in items),
        }

