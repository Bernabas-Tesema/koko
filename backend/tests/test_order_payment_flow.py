"""End-to-end order lifecycle: checkout → Chapa payment → restaurant → driver → settlement."""

import hashlib
import hmac
import json
from decimal import Decimal
from unittest import mock

import pytest
from django.utils import timezone

from apps.cart.models import Cart, CartItem
from apps.categories.models import Category
from apps.drivers.models import DriverProfile
from apps.foods.models import FoodItem
from apps.notifications.models import Notification
from apps.orders.models import Order
from apps.orders.services import OrderService
from apps.payments.models import Payment, Wallet
from apps.restaurants.models import Restaurant
from apps.users.models import BusinessProfile, CustomerAddress, CustomerProfile, User

pytestmark = pytest.mark.django_db


@pytest.fixture
def world(roles):
    owner = User.objects.create_user(
        "0911000001", "pass12345", full_name="Owner", role=roles["business_owner"], status="active"
    )
    profile = BusinessProfile.objects.create(
        user=owner,
        business_name="Abay Kitchen",
        owner_name="Owner",
        business_type="restaurant",
        address="Sikela",
        latitude=Decimal("6.0333"),
        longitude=Decimal("37.5500"),
        approval_status="approved",
    )
    restaurant = Restaurant.objects.create(
        owner=owner,
        business_profile=profile,
        name="Abay Kitchen",
        address="Sikela",
        latitude=Decimal("6.0333"),
        longitude=Decimal("37.5500"),
        is_open=True,
        min_order_amount=Decimal("50"),
    )
    category = Category.objects.create(name="Ethiopian", slug="ethiopian")
    food = FoodItem.objects.create(
        restaurant=restaurant, category=category, name="Shiro", price=Decimal("150"), stock=10
    )
    customer_user = User.objects.create_user(
        "0922000002", "pass12345", full_name="Sara Bekele", role=roles["customer"], status="active",
        language="am",
    )
    customer = CustomerProfile.objects.create(user=customer_user)
    CustomerAddress.objects.create(
        customer=customer,
        address_line="Secha, Arba Minch",
        latitude=Decimal("6.0400"),
        longitude=Decimal("37.5550"),
        is_default=True,
    )
    driver_user = User.objects.create_user(
        "0933000003", "pass12345", full_name="Dawit", role=roles["delivery_driver"], status="active"
    )
    driver = DriverProfile.objects.create(
        user=driver_user,
        vehicle_type="motorcycle",
        plate_number="AM-123",
        emergency_contact_name="X",
        emergency_contact_phone="0911",
        status=DriverProfile.Status.ONLINE,
        current_latitude=Decimal("6.0340"),
        current_longitude=Decimal("37.5510"),
    )
    return dict(owner=owner, restaurant=restaurant, food=food, customer=customer, driver=driver)


def _fill_cart(world, qty=2):
    cart, _ = Cart.objects.get_or_create(customer=world["customer"])
    cart.restaurant = world["restaurant"]
    cart.save()
    CartItem.objects.create(cart=cart, food=world["food"], quantity=qty, unit_price=world["food"].price)
    return cart


def _client_for(api_client, user):
    api_client.force_authenticate(user)
    return api_client


@pytest.fixture
def chapa_sim(settings):
    settings.DEBUG = True
    settings.CHAPA_SECRET_KEY = ""
    settings.CHAPA_WEBHOOK_SECRET = ""
    settings.PUBLIC_BASE_URL = "http://testserver"


def _run_on_commit(django_capture_on_commit_callbacks):
    return django_capture_on_commit_callbacks(execute=True)


def test_chapa_checkout_hidden_from_restaurant_until_paid(
    api_client, world, chapa_sim, django_capture_on_commit_callbacks
):
    _fill_cart(world)
    client = _client_for(api_client, world["customer"].user)
    with django_capture_on_commit_callbacks(execute=True):
        res = client.post("/api/v1/orders/checkout/", {"payment_method": "chapa"}, format="json")
    assert res.status_code == 201, res.content
    data = res.json()["data"]
    assert data["status"] == "awaiting_payment"
    assert data["checkout_url"].startswith("http://testserver/api/v1/payments/chapa/simulate/")
    assert len(data["delivery_pin"]) == 4
    order = Order.objects.get(id=data["id"])
    world["food"].refresh_from_db()
    assert world["food"].stock == 8

    # Restaurant can't see it yet.
    owner_client = _client_for(api_client, world["owner"])
    assert owner_client.get("/api/v1/orders/").json()["data"]["results"] == [] or \
        owner_client.get("/api/v1/orders/").json()["data"] == []

    # Customer completes payment on the (simulated) hosted page.
    payment = order.payment
    api_client.force_authenticate(None)
    with django_capture_on_commit_callbacks(execute=True):
        res = api_client.post(f"/api/v1/payments/chapa/simulate/{payment.provider_reference}/", {"outcome": "success"})
    assert res.status_code == 302
    order.refresh_from_db()
    payment.refresh_from_db()
    assert payment.status == Payment.Status.PAID
    assert order.status == Order.Status.PENDING
    assert order.confirmed_at is not None
    # Customer got an Amharic confirmation, restaurant got the new-order alert.
    assert Notification.objects.filter(user=world["customer"].user, title="ትዕዛዝዎ ተረጋግጧል").exists()
    assert Notification.objects.filter(user=world["owner"], data__type="new_order").exists()


def test_order_number_sms_sent_on_confirmation(api_client, world, django_capture_on_commit_callbacks):
    _fill_cart(world)
    client = _client_for(api_client, world["customer"].user)
    with mock.patch("apps.orders.services.send_sms") as sms, django_capture_on_commit_callbacks(execute=True):
        res = client.post("/api/v1/orders/checkout/", {"payment_method": "cod"}, format="json")
    assert res.status_code == 201
    number = res.json()["data"]["order_number"]
    phones = [c.args[0] for c in sms.call_args_list]
    texts = [c.args[1] for c in sms.call_args_list]
    assert "0922000002" in phones
    assert any(number in text and "ኮኮ" in text for text in texts)  # Amharic customer SMS


def test_full_cod_delivery_settles_wallets(api_client, world, django_capture_on_commit_callbacks):
    _fill_cart(world)
    customer_client = _client_for(api_client, world["customer"].user)
    with django_capture_on_commit_callbacks(execute=True):
        order_id = customer_client.post(
            "/api/v1/orders/checkout/", {"payment_method": "cod"}, format="json"
        ).json()["data"]["id"]
    order = Order.objects.get(id=order_id)
    owner = world["owner"]
    with django_capture_on_commit_callbacks(execute=True):
        for st in ("accepted", "preparing", "ready"):
            OrderService.update_status(order, st, user=owner, enforce_business=True)
    from apps.drivers.services import DriverAssignmentService

    driver = world["driver"]
    with django_capture_on_commit_callbacks(execute=True):
        DriverAssignmentService.claim_order(order_id=order.id, driver=driver)
        for st in ("arrived_at_restaurant", "picked_up", "on_the_way"):
            OrderService.update_status(order, st, user=driver.user, enforce_driver=True)
        with pytest.raises(ValueError, match="PIN"):
            OrderService.update_status(order, "delivered", user=driver.user, enforce_driver=True, delivery_pin="0000x")
        order.refresh_from_db()
        OrderService.update_status(
            order, "delivered", user=driver.user, enforce_driver=True, delivery_pin=order.delivery_pin
        )
    order.refresh_from_db()
    assert order.is_settled
    food_total = order.subtotal - order.discount_amount
    assert order.platform_commission == (food_total * Decimal("0.15")).quantize(Decimal("0.01"))
    assert Wallet.objects.get(user=owner).balance == order.restaurant_payout
    # Driver earned the delivery fee but holds the cash total → owes KOKO the difference.
    assert Wallet.objects.get(user=driver.user).balance == order.delivery_fee - order.total_amount
    assert order.payment.status == Payment.Status.PAID
    driver.refresh_from_db()
    assert driver.total_deliveries == 1


def test_customer_cancel_restores_stock_and_refunds(api_client, world, chapa_sim, django_capture_on_commit_callbacks):
    _fill_cart(world, qty=3)
    client = _client_for(api_client, world["customer"].user)
    with django_capture_on_commit_callbacks(execute=True):
        order_id = client.post("/api/v1/orders/checkout/", {"payment_method": "chapa"}, format="json").json()["data"]["id"]
    order = Order.objects.get(id=order_id)
    payment = order.payment
    payment.provider_response = {"simulated_status": "success"}
    payment.save()
    from apps.payments.services import PaymentService

    with django_capture_on_commit_callbacks(execute=True):
        PaymentService.verify_and_apply(payment)
        res = client.post(f"/api/v1/orders/{order_id}/cancel/", {"reason": "Changed my mind"}, format="json")
    assert res.status_code == 200, res.content
    payment.refresh_from_db()
    world["food"].refresh_from_db()
    assert payment.status == Payment.Status.REFUNDED
    assert world["food"].stock == 10


def test_unpaid_orders_expire(api_client, world, chapa_sim, django_capture_on_commit_callbacks):
    _fill_cart(world)
    client = _client_for(api_client, world["customer"].user)
    order_id = client.post("/api/v1/orders/checkout/", {"payment_method": "chapa"}, format="json").json()["data"]["id"]
    Order.objects.filter(id=order_id).update(created_at=timezone.now() - timezone.timedelta(minutes=30))
    with django_capture_on_commit_callbacks(execute=True):
        assert OrderService.expire_unpaid() == 1
    order = Order.objects.get(id=order_id)
    assert order.status == Order.Status.CANCELLED
    assert order.cancelled_by == "system"
    assert order.payment.status == Payment.Status.CANCELLED


def test_minimum_order_and_closed_restaurant(api_client, world):
    _fill_cart(world, qty=0)
    client = _client_for(api_client, world["customer"].user)
    res = client.post("/api/v1/orders/checkout/", {"payment_method": "cod"}, format="json")
    assert res.status_code == 400
    assert "Minimum order" in json.dumps(res.json())

    world["restaurant"].is_open = False
    world["restaurant"].save()
    CartItem.objects.all().update(quantity=2)
    res = client.post("/api/v1/orders/checkout/", {"payment_method": "cod"}, format="json")
    assert res.status_code == 400
    assert "closed" in json.dumps(res.json())


def test_webhook_signature(settings, api_client, world):
    settings.CHAPA_WEBHOOK_SECRET = "whsec"
    body = json.dumps({"tx_ref": "nope", "status": "success"}).encode()
    bad = api_client.generic("POST", "/api/v1/payments/chapa/webhook/", body, content_type="application/json",
                             HTTP_X_CHAPA_SIGNATURE="bad")
    assert bad.status_code == 401
    sig = hmac.new(b"whsec", body, hashlib.sha256).hexdigest()
    ok = api_client.generic("POST", "/api/v1/payments/chapa/webhook/", body, content_type="application/json",
                            HTTP_X_CHAPA_SIGNATURE=sig)
    assert ok.status_code == 200


def test_chapa_amount_mismatch_is_not_marked_paid(api_client, world, settings, django_capture_on_commit_callbacks):
    settings.CHAPA_SECRET_KEY = "CHASECK_TEST-xyz"
    _fill_cart(world)
    client = _client_for(api_client, world["customer"].user)

    class Resp:
        def __init__(self, body, code=200):
            self._b, self.status_code = body, code

        def json(self):
            return self._b

    init = Resp({"status": "success", "message": "Hosted Link", "data": {"checkout_url": "https://checkout.chapa.co/x"}})
    with mock.patch("apps.payments.chapa.requests.request", return_value=init) as req:
        order_id = client.post("/api/v1/orders/checkout/", {"payment_method": "chapa"}, format="json").json()["data"]["id"]
        sent = req.call_args.kwargs["json"]
        assert sent["currency"] == "ETB" and sent["phone_number"] == "0922000002"
    verify = Resp({"status": "success", "data": {"status": "success", "amount": "1.00", "currency": "ETB"}})
    with mock.patch("apps.payments.chapa.requests.request", return_value=verify), \
            django_capture_on_commit_callbacks(execute=True):
        res = client.post(f"/api/v1/payments/orders/{order_id}/verify/")
    assert res.json()["data"]["status"] == "failed"
    assert Order.objects.get(id=order_id).status == Order.Status.AWAITING_PAYMENT


def test_admin_console_endpoints(api_client, world, roles, django_capture_on_commit_callbacks):
    admin = User.objects.create_superuser("0900000000", "adminpass1")
    _fill_cart(world)
    customer_client = _client_for(api_client, world["customer"].user)
    with django_capture_on_commit_callbacks(execute=True):
        customer_client.post("/api/v1/orders/checkout/", {"payment_method": "cod"}, format="json")
    client = _client_for(api_client, admin)
    for url in (
        "/api/v1/admin/dashboard/",
        "/api/v1/admin/live/",
        "/api/v1/admin/users/?role=customer&search=Sara",
        "/api/v1/admin/foods/",
        "/api/v1/admin/withdrawals/",
        "/api/v1/admin/driver-cash/",
        "/api/v1/admin/transactions/",
        "/api/v1/admin/tickets/",
        "/api/v1/admin/reviews/",
        "/api/v1/admin/audit-logs/",
        "/api/v1/admin/orders/?status=active&search=Sara",
        "/api/v1/admin/payments/",
    ):
        res = client.get(url)
        assert res.status_code == 200, (url, res.content[:300])
    dash = client.get("/api/v1/admin/dashboard/").json()["data"]
    assert dash["kpis"]["orders_today"] == 1
    assert len(dash["series"]) == 14
    orders = client.get("/api/v1/admin/orders/?status=active").json()["data"]
    assert orders[0]["customer_name"] == "Sara Bekele"
    detail = client.get(f"/api/v1/admin/orders/{orders[0]['id']}/").json()["data"]
    assert detail["items"][0]["food_name"] == "Shiro"
    # non-admins are blocked
    assert _client_for(api_client, world["owner"]).get("/api/v1/admin/dashboard/").status_code == 403


@pytest.mark.django_db
def test_cart_prices_extras_server_side(api_client, world):
    from apps.foods.models import FoodExtra

    food = world["food"]
    customer_client = _client_for(api_client, world["customer"].user)

    cheese = FoodExtra.objects.create(food=food, name="Cheese", price=30)
    hidden = FoodExtra.objects.create(food=food, name="Gone", price=99, is_available=False)
    res = customer_client.post(
        "/api/v1/cart/items/",
        {"food_id": str(food.id), "quantity": 2, "customizations": {"extras": [str(cheese.id), str(hidden.id)]}},
        format="json",
    )
    assert res.status_code == 201, res.content
    line = res.json()["data"]["items"][0]
    assert line["customizations"]["extras"] == [str(cheese.id)]
    assert float(line["unit_price"]) == float(food.effective_price) + 30
    # A plain portion of the same food is a separate line.
    customer_client.post("/api/v1/cart/items/", {"food_id": str(food.id), "quantity": 1}, format="json")
    assert len(customer_client.get("/api/v1/cart/").json()["data"]["items"]) == 2
