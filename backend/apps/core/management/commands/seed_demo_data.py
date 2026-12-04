"""Seed a realistic Arba Minch marketplace for local development / demos.

    python manage.py seed_roles
    python manage.py seed_demo_accounts
    python manage.py seed_demo_data            # add --orders 120 for more history

Creates restaurants (with owners), menus, drivers, customers and a few weeks of
orders in every state, so the mobile apps and the React admin have data to show.
Safe to run more than once (restaurants/users are reused by phone number).
"""

import random
from datetime import timedelta
from decimal import Decimal

from django.core.management.base import BaseCommand
from django.db import transaction
from django.utils import timezone

from apps.categories.models import Category
from apps.drivers.models import DriverProfile
from apps.foods.models import FoodItem
from apps.orders.models import Order, OrderItem, OrderStatusHistory
from apps.payments.models import Payment, Wallet
from apps.restaurants.models import City, Coupon, DeliveryFeeRule, Promotion, Restaurant
from apps.users.models import BusinessProfile, CustomerAddress, CustomerProfile, Role, User

CENTER = (6.0333, 37.5500)  # Arba Minch

CATEGORIES = [
    ("Ethiopian", "የኢትዮጵያ ምግብ"),
    ("Burgers", "በርገር"),
    ("Pizza", "ፒዛ"),
    ("Coffee", "ቡና"),
    ("Fish", "አሳ"),
    ("Breakfast", "ቁርስ"),
    ("Juice", "ጭማቂ"),
    ("Pastry", "ኬክ"),
]

RESTAURANTS = [
    ("Lake Abaya Fish House", "Fresh Tilapia from Lake Chamo, fried or grilled.", "Fish", [
        ("Whole Fried Tilapia", 320), ("Fish Goulash", 260), ("Fish Cutlet", 240), ("Lab Lab Salad", 90)]),
    ("Habesha Kitchen", "Classic Ethiopian dishes, injera baked fresh every morning.", "Ethiopian", [
        ("Special Beyaynetu", 220), ("Doro Wat", 380), ("Shiro Tegabino", 150), ("Tibs Firfir", 260), ("Kitfo", 420)]),
    ("Secha Burger Co.", "Smash burgers, crispy fries and thick shakes.", "Burgers", [
        ("Classic Smash", 280), ("Double Cheese", 360), ("Chicken Crunch", 300), ("Loaded Fries", 140)]),
    ("Chamo Pizzeria", "Wood-fired pizza with local cheese.", "Pizza", [
        ("Margherita", 340), ("Tuna & Onion", 390), ("Beef Suqaar Pizza", 420), ("Veggie Supreme", 360)]),
    ("Gamo Coffee Roasters", "Single-origin Gamo highland coffee and pastries.", "Coffee", [
        ("Macchiato", 45), ("Spris", 55), ("Buna (Jebena)", 40), ("Croissant", 70)]),
    ("Sunrise Breakfast", "Ful, chechebsa and fresh juice all morning.", "Breakfast", [
        ("Special Ful", 120), ("Chechebsa", 130), ("Enkulal Firfir", 110), ("Avocado Juice", 80)]),
    ("Nech Sar Juice Bar", "Layered spris, mango and papaya juices.", "Juice", [
        ("Mango Juice", 70), ("Spris Juice", 85), ("Papaya Juice", 65)]),
    ("Sikela Bakery", "Cakes, bread and birthday orders.", "Pastry", [
        ("Black Forest Slice", 90), ("Mille-feuille", 80), ("Dabo Kolo (250g)", 60)]),
]

FIRST = ["Abel", "Sara", "Dawit", "Hana", "Yonas", "Meron", "Kidus", "Liya", "Natnael", "Bethel", "Eyob", "Ruth"]
LAST = ["Bekele", "Tesfaye", "Alemu", "Girma", "Haile", "Mekonnen", "Worku", "Abebe"]


def _jitter(base, km=2.5):
    return Decimal(str(round(base + random.uniform(-km, km) / 111, 6)))


class Command(BaseCommand):
    help = "Seed restaurants, menus, drivers, customers and order history"

    def add_arguments(self, parser):
        parser.add_argument("--orders", type=int, default=80)
        parser.add_argument("--seed", type=int, default=7)

    @transaction.atomic
    def handle(self, *args, **opts):
        random.seed(opts["seed"])
        roles = {code: Role.objects.get_or_create(code=code, defaults={"name": code.replace("_", " ").title()})[0]
                 for code in Role.Code.values}

        city, _ = City.objects.get_or_create(name="Arba Minch", defaults={"name_am": "አርባ ምንጭ", "delivery_fee": 25})
        for lo, hi, fee in ((0, 2, 25), (2, 4, 35), (4, 7, 50), (7, 12, 70)):
            DeliveryFeeRule.objects.get_or_create(city=city, min_distance_km=lo, max_distance_km=hi, defaults={"fee": fee})

        cats = {}
        for i, (name, am) in enumerate(CATEGORIES):
            cats[name], _ = Category.objects.get_or_create(
                slug=name.lower(), defaults={"name": name, "name_am": am, "sort_order": i}
            )

        restaurants = []
        for i, (name, desc, cat, menu) in enumerate(RESTAURANTS):
            phone = f"+2519110100{i:02d}"
            owner = User.objects.filter(phone=phone).first() or User.objects.create_user(
                phone, "demo1234", full_name=f"{name} Owner", role=roles["business_owner"], status="active",
                phone_verified=True,
            )
            lat, lng = _jitter(CENTER[0]), _jitter(CENTER[1])
            profile, _ = BusinessProfile.objects.get_or_create(
                user=owner,
                defaults=dict(business_name=name, owner_name=owner.full_name, business_type="restaurant",
                              address="Arba Minch", latitude=lat, longitude=lng, approval_status="approved",
                              approved_at=timezone.now()),
            )
            r, created = Restaurant.objects.get_or_create(
                owner=owner, name=name,
                defaults=dict(business_profile=profile, description=desc, phone=phone, address=random.choice(
                    ["Sikela", "Secha", "Kulfo", "Limat", "Chamo"]) + ", Arba Minch", latitude=lat, longitude=lng,
                    delivery_radius_km=8, min_order_amount=random.choice([0, 100, 150]),
                    avg_prep_time_minutes=random.choice([15, 20, 25, 30]), is_open=True,
                    is_featured=i < 3, rating=Decimal(str(round(random.uniform(4.0, 4.9), 1))),
                    rating_count=random.randint(20, 400)),
            )
            if created:
                for j, (food, price) in enumerate(menu):
                    FoodItem.objects.create(
                        restaurant=r, category=cats[cat], name=food, price=Decimal(price),
                        description=f"{food} from {name}", preparation_time=random.choice([10, 15, 20]),
                        is_popular=j == 0, is_recommended=j == 1, sort_order=j,
                        rating=Decimal(str(round(random.uniform(4.0, 5.0), 1))), rating_count=random.randint(5, 120),
                    )
            restaurants.append(r)
        # A pending partner to review in the admin console.
        if not User.objects.filter(phone="+251911019999").exists():
            u = User.objects.create_user("+251911019999", "demo1234", full_name="Tsion Desta",
                                         role=roles["business_owner"], status="pending")
            BusinessProfile.objects.create(user=u, business_name="Tsion's Injera House", owner_name="Tsion Desta",
                                           business_type="restaurant", address="Shecha, Arba Minch",
                                           latitude=_jitter(CENTER[0]), longitude=_jitter(CENTER[1]), tin_number="0045123987")

        drivers = []
        for i in range(8):
            phone = f"+2519130200{i:02d}"
            user = User.objects.filter(phone=phone).first() or User.objects.create_user(
                phone, "demo1234", full_name=f"{random.choice(FIRST)} {random.choice(LAST)}",
                role=roles["delivery_driver"], status="active" if i < 7 else "pending",
            )
            d, _ = DriverProfile.objects.get_or_create(
                user=user,
                defaults=dict(vehicle_type="motorcycle" if i % 3 else "bicycle", plate_number=f"AM-{3100 + i}",
                              emergency_contact_name="Family", emergency_contact_phone="+251911000111",
                              status=["online", "online", "online", "offline", "online", "offline", "offline", "pending"][i],
                              current_latitude=_jitter(CENTER[0]), current_longitude=_jitter(CENTER[1]),
                              last_location_at=timezone.now(), rating=Decimal(str(round(random.uniform(4.3, 5), 1)))),
            )
            if d.status != "pending":
                drivers.append(d)

        customers = []
        for i in range(12):
            phone = f"+2519220300{i:02d}"
            user = User.objects.filter(phone=phone).first() or User.objects.create_user(
                phone, "demo1234", full_name=f"{FIRST[i]} {random.choice(LAST)}", role=roles["customer"],
                status="active", phone_verified=True, language="am" if i % 3 == 0 else "en",
            )
            c, created = CustomerProfile.objects.get_or_create(user=user)
            if created:
                CustomerAddress.objects.create(customer=c, label="home", address_line=f"{random.choice(['Secha', 'Sikela', 'Kulfo'])}, Arba Minch",
                                               latitude=_jitter(CENTER[0], 3), longitude=_jitter(CENTER[1], 3), is_default=True)
            customers.append(c)

        now = timezone.now()
        Coupon.objects.get_or_create(code="KOKO20", defaults=dict(description="20% off your first order", discount_type="percent",
                                     discount_value=20, max_discount=100, starts_at=now - timedelta(days=3), ends_at=now + timedelta(days=30)))
        Promotion.objects.get_or_create(title="Free delivery weekend", defaults=dict(description="No delivery fee on Habesha Kitchen",
                                        restaurant=restaurants[1], starts_at=now - timedelta(days=1), ends_at=now + timedelta(days=6)))

        if Order.objects.exists():
            self.stdout.write("Orders already exist — skipping order history.")
        else:
            self._orders(opts["orders"], restaurants, customers, drivers)
        self.stdout.write(self.style.SUCCESS(
            f"Seeded {len(restaurants)} restaurants, {len(drivers)} drivers, {len(customers)} customers. "
            "Partner/driver/customer demo passwords: demo1234"))

    def _orders(self, count, restaurants, customers, drivers):
        from apps.orders.services import OrderService

        now = timezone.now()
        flow = ["pending", "accepted", "preparing", "ready", "driver_accepted", "picked_up", "on_the_way", "delivered"]
        for n in range(count):
            r = random.choice(restaurants)
            c = random.choice(customers)
            age = timedelta(minutes=random.randint(3, 60)) if n < 10 else timedelta(days=random.uniform(0, 21))
            created = now - age
            if n < 10:
                status = random.choice(["awaiting_payment", "pending", "accepted", "preparing", "ready", "driver_accepted", "picked_up", "on_the_way"])
            else:
                status = random.choices(["delivered", "cancelled", "rejected"], weights=[85, 10, 5])[0]
            foods = list(r.foods.all())
            picks = random.sample(foods, k=min(len(foods), random.randint(1, 3)))
            subtotal = Decimal("0")
            lines = []
            for f in picks:
                q = random.randint(1, 3)
                subtotal += f.price * q
                lines.append((f, q))
            fee = Decimal(random.choice([25, 35, 50]))
            tax = (subtotal * Decimal("0.05")).quantize(Decimal("0.01"))
            total = subtotal + fee + tax + Decimal("10")
            addr = c.addresses.first()
            method = random.choices(["chapa", "cod"], weights=[60, 40])[0]
            if status == "awaiting_payment":
                method = "chapa"
            driver = random.choice(drivers) if status in flow[4:] else None
            order = Order.objects.create(
                order_number=OrderService._order_number(), customer=c, restaurant=r, driver=driver, status=status,
                delivery_address=addr.address_line, delivery_latitude=addr.latitude, delivery_longitude=addr.longitude,
                subtotal=subtotal, delivery_fee=fee, tax_amount=tax, service_fee=Decimal("10"), total_amount=total,
                delivery_pin=OrderService._delivery_pin(),
            )
            for f, q in lines:
                OrderItem.objects.create(order=order, food=f, food_name=f.name, unit_price=f.price, quantity=q, line_total=f.price * q)
            confirmed = created + timedelta(minutes=1)
            updates = {"created_at": created, "confirmed_at": None if status == "awaiting_payment" else confirmed}
            if status == "delivered":
                commission = (subtotal * Decimal("0.15")).quantize(Decimal("0.01"))
                updates.update(delivered_at=confirmed + timedelta(minutes=random.randint(22, 55)), driver=random.choice(drivers),
                               platform_commission=commission, restaurant_payout=subtotal - commission, driver_payout=fee, is_settled=True)
            if status in ("cancelled", "rejected"):
                updates.update(cancelled_at=confirmed + timedelta(minutes=4), cancelled_by="restaurant" if status == "rejected" else "customer",
                               cancellation_reason="Out of ingredients" if status == "rejected" else "Changed my mind")
            Order.objects.filter(pk=order.pk).update(**updates)
            path = flow[: flow.index(status) + 1] if status in flow else ["pending", status] if status != "awaiting_payment" else [status]
            for k, st in enumerate(path):
                h = OrderStatusHistory.objects.create(order=order, status=st, note="")
                OrderStatusHistory.objects.filter(pk=h.pk).update(created_at=created + timedelta(minutes=k * 4))
            paid = status == "delivered" or (method == "chapa" and status not in ("awaiting_payment",))
            p = Payment.objects.create(
                order=order, method=method, amount=total,
                status="paid" if paid else ("refunded" if status in ("cancelled", "rejected") and method == "chapa" else "pending"),
                paid_at=(created + timedelta(minutes=1)) if paid else None,
                provider_reference=f"{order.order_number}-1-seed" if method == "chapa" else "",
            )
            Payment.objects.filter(pk=p.pk).update(created_at=created)
            if status == "delivered":
                for user, amount in ((r.owner, subtotal * Decimal("0.85")), (updates["driver"].user, fee)):
                    w, _ = Wallet.objects.get_or_create(user=user)
                    w.balance += amount.quantize(Decimal("0.01"))
                    w.save()
