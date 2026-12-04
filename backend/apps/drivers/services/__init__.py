from decimal import Decimal

from django.db import transaction
from django.db.models import F
from django.utils import timezone

from apps.cart.services import haversine_km
from apps.drivers.models import DriverProfile
from apps.notifications.services import NotificationService
from apps.orders.models import Order
from apps.orders.services import OrderService
from apps.payments.models import Transaction, Wallet


class DriverAssignmentService:
    @staticmethod
    @transaction.atomic
    def claim_order(*, order_id, driver: DriverProfile) -> Order:
        """Atomically claim a READY unassigned order. Raises ValueError on conflict."""
        if driver.status != DriverProfile.Status.ONLINE:
            raise ValueError("Go online to claim deliveries")
        active = Order.objects.filter(
            driver=driver,
            status__in=[
                Order.Status.DRIVER_ASSIGNED,
                Order.Status.DRIVER_ACCEPTED,
                Order.Status.ARRIVED_AT_RESTAURANT,
                Order.Status.PICKED_UP,
                Order.Status.ON_THE_WAY,
                Order.Status.ARRIVED_AT_CUSTOMER,
            ],
        ).exists()
        if active:
            raise ValueError("Finish your active delivery first")
        from django.conf import settings as dj_settings

        owed = -WalletService.balance(driver.user)
        if owed > Decimal(str(dj_settings.DRIVER_COD_CASH_LIMIT)):
            raise ValueError(
                f"You are holding {owed:.0f} ETB of cash. Settle it with KOKO before taking new deliveries."
            )

        order = (
            Order.objects.select_for_update()
            .filter(id=order_id, status=Order.Status.READY, driver__isnull=True)
            .select_related("restaurant", "customer__user")
            .first()
        )
        if not order:
            raise ValueError("This delivery is no longer available")

        order.driver = driver
        order.save(update_fields=["driver", "updated_at"])
        OrderService.update_status(
            order,
            Order.Status.DRIVER_ACCEPTED,
            user=driver.user,
            note="Driver claimed delivery",
            enforce_driver=True,
        )
        order.refresh_from_db()
        NotificationService.notify_key(
            order.restaurant.owner,
            "business.driver_assigned",
            data={"order_id": str(order.id), "type": "driver_assigned"},
            audience="business",
            driver=driver.user.full_name,
            order_number=order.order_number,
        )
        return order

    @staticmethod
    def available_offers(*, driver: DriverProfile, max_km: float = 12.0):
        qs = (
            Order.objects.filter(status=Order.Status.READY, driver__isnull=True)
            .select_related("restaurant", "customer__user")
            .prefetch_related("items")
            .order_by("created_at")[:30]
        )
        if driver.current_latitude is None or driver.current_longitude is None:
            return list(qs)
        nearby = []
        for order in qs:
            dist = haversine_km(
                order.restaurant.latitude,
                order.restaurant.longitude,
                driver.current_latitude,
                driver.current_longitude,
            )
            if dist <= max_km:
                nearby.append(order)
        return nearby

    @staticmethod
    def find_nearest_driver(order: Order, max_km: float = 10.0):
        drivers = DriverProfile.objects.filter(
            status=DriverProfile.Status.ONLINE,
            current_latitude__isnull=False,
            current_longitude__isnull=False,
        )
        best = None
        best_distance = None
        for driver in drivers:
            dist = haversine_km(
                order.restaurant.latitude,
                order.restaurant.longitude,
                driver.current_latitude,
                driver.current_longitude,
            )
            if dist <= max_km and (best_distance is None or dist < best_distance):
                best = driver
                best_distance = dist
        return best

    @staticmethod
    @transaction.atomic
    def auto_assign(order: Order):
        driver = DriverAssignmentService.find_nearest_driver(order)
        if not driver:
            return None
        order.driver = driver
        order.save(update_fields=["driver", "updated_at"])
        OrderService.update_status(order, Order.Status.DRIVER_ASSIGNED, note="Auto assigned")
        NotificationService.notify_user(
            driver.user,
            title="New Delivery",
            body=f"New delivery request {order.order_number}",
            data={"order_id": str(order.id)},
            audience="driver",
        )
        return driver

    @staticmethod
    def update_gps(driver: DriverProfile, *, latitude, longitude, speed=None, heading=None, order=None):
        from apps.drivers.models import DriverLocationHistory
        from apps.orders.models import OrderGPSPoint

        driver.current_latitude = latitude
        driver.current_longitude = longitude
        driver.last_location_at = timezone.now()
        driver.save(update_fields=["current_latitude", "current_longitude", "last_location_at", "updated_at"])
        DriverLocationHistory.objects.create(
            driver=driver,
            order=order,
            latitude=latitude,
            longitude=longitude,
            speed=speed,
            heading=heading,
        )
        if order:
            OrderGPSPoint.objects.create(
                order=order,
                driver=driver,
                latitude=latitude,
                longitude=longitude,
                speed=speed,
                heading=heading,
            )
        return driver


class WalletService:
    @staticmethod
    @transaction.atomic
    def credit(user, amount: Decimal, *, reference="", metadata=None):
        wallet, _ = Wallet.objects.select_for_update().get_or_create(user=user)
        wallet.balance = F("balance") + amount
        wallet.save(update_fields=["balance", "updated_at"])
        wallet.refresh_from_db()
        return Transaction.objects.create(
            user=user,
            tx_type=Transaction.TxType.EARNING,
            amount=amount,
            balance_after=wallet.balance,
            reference=reference,
            metadata=metadata or {},
        )

    @staticmethod
    @transaction.atomic
    def debit(user, amount: Decimal, *, tx_type=Transaction.TxType.CASH_COLLECTED, reference="", metadata=None):
        """Debit a wallet. May go negative (e.g. COD cash the driver owes the platform)."""
        wallet, _ = Wallet.objects.select_for_update().get_or_create(user=user)
        wallet.balance = F("balance") - amount
        wallet.save(update_fields=["balance", "updated_at"])
        wallet.refresh_from_db()
        return Transaction.objects.create(
            user=user,
            tx_type=tx_type,
            amount=amount,
            balance_after=wallet.balance,
            reference=reference,
            metadata=metadata or {},
        )

    @staticmethod
    def balance(user) -> Decimal:
        wallet = Wallet.objects.filter(user=user).first()
        return wallet.balance if wallet else Decimal("0")

    @staticmethod
    @transaction.atomic
    def request_withdrawal(user, *, amount: Decimal, account_name, account_number, bank_name, note=""):
        from apps.payments.models import WithdrawalRequest

        if amount <= 0:
            raise ValueError("Amount must be positive")
        wallet, _ = Wallet.objects.select_for_update().get_or_create(user=user)
        if wallet.is_locked:
            raise ValueError("Wallet is locked")
        if wallet.balance < amount:
            raise ValueError("Insufficient balance")
        withdrawal = WithdrawalRequest.objects.create(
            wallet=wallet,
            amount=amount,
            account_name=account_name,
            account_number=account_number,
            bank_name=bank_name,
            note=note,
        )
        wallet.balance = F("balance") - amount
        wallet.save(update_fields=["balance", "updated_at"])
        wallet.refresh_from_db()
        Transaction.objects.create(
            user=user,
            tx_type=Transaction.TxType.WITHDRAWAL,
            amount=amount,
            balance_after=wallet.balance,
            reference=str(withdrawal.id),
            metadata={"withdrawal_id": str(withdrawal.id)},
            status="pending",
        )
        return withdrawal

