from decimal import Decimal
from math import asin, cos, radians, sin, sqrt

from django.conf import settings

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
    def apply(code: str, subtotal: Decimal, restaurant=None, customer=None) -> tuple[Decimal, Coupon]:
        """Validate a coupon and return the food discount it would give on its own."""
        from apps.rewards.services import DiscountEngine

        coupon = DiscountEngine.validate_coupon(code, customer=customer, restaurant=restaurant, subtotal=subtotal)
        food, _ = DiscountEngine._deal_value(
            coupon.discount_type, coupon.discount_value, coupon.max_discount, coupon.min_order_amount, subtotal, Decimal("0")
        )
        return food, coupon


class CartPricingService:
    @staticmethod
    def totals(cart, *, customer_lat=None, customer_lng=None) -> dict:
        """Full price breakdown, including deals, coupon and gift (see apps.rewards.services)."""
        from apps.rewards.services import DiscountEngine

        return DiscountEngine.price(cart, customer_lat=customer_lat, customer_lng=customer_lng).as_dict()
