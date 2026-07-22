from decimal import Decimal
from datetime import timedelta

import pytest
from django.utils import timezone

from apps.cart.services import CouponEngine, DeliveryFeeCalculator, haversine_km
from apps.restaurants.models import Coupon, Restaurant
from apps.users.models import Role, User


@pytest.mark.django_db
def test_haversine_same_point():
    assert haversine_km(6.03, 37.55, 6.03, 37.55) == 0


@pytest.mark.django_db
def test_coupon_percent(roles):
    owner = User.objects.create_user(
        phone="+251911000099",
        password="pass12345",
        full_name="Owner",
        role=roles[Role.Code.BUSINESS_OWNER],
        status="active",
    )
    restaurant = Restaurant.objects.create(
        owner=owner,
        name="Test Kitchen",
        address="Arba Minch",
        latitude=Decimal("6.030000"),
        longitude=Decimal("37.550000"),
    )
    Coupon.objects.create(
        code="KOKO10",
        discount_type=Coupon.DiscountType.PERCENT,
        discount_value=Decimal("10"),
        min_order_amount=Decimal("0"),
        starts_at=timezone.now() - timedelta(days=1),
        ends_at=timezone.now() + timedelta(days=30),
        restaurant=restaurant,
    )
    discount, coupon = CouponEngine.apply("KOKO10", Decimal("200"), restaurant)
    assert coupon.code == "KOKO10"
    assert discount == Decimal("20.00")


@pytest.mark.django_db
def test_delivery_fee_outside_radius(roles):
    owner = User.objects.create_user(
        phone="+251911000098",
        password="pass12345",
        full_name="Owner2",
        role=roles[Role.Code.BUSINESS_OWNER],
        status="active",
    )
    restaurant = Restaurant.objects.create(
        owner=owner,
        name="Far Kitchen",
        address="Arba Minch",
        latitude=Decimal("6.030000"),
        longitude=Decimal("37.550000"),
        delivery_radius_km=Decimal("1.00"),
    )
    with pytest.raises(ValueError, match="Outside delivery radius"):
        DeliveryFeeCalculator.calculate(
            restaurant=restaurant,
            customer_lat=6.1,
            customer_lng=37.7,
        )
