from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsBusinessOwner, IsDriver
from apps.common.responses import success_response
from decimal import Decimal

from apps.drivers.api.v1.serializers import (
    AvailabilitySerializer,
    DriverOrderSerializer,
    DriverProfileSerializer,
    DriverRegisterSerializer,
    DriverReviewSerializer,
    DriverStatusUpdateSerializer,
    GPSUpdateSerializer,
    WalletSerializer,
    WithdrawalRequestSerializer,
    WithdrawSerializer,
)
from apps.drivers.models import DriverProfile
from apps.drivers.services import DriverAssignmentService, WalletService
from apps.notifications.models import Notification
from apps.orders.models import Order
from apps.orders.services import OrderService
from apps.payments.models import Wallet
from apps.reviews.models import DriverReview


def _get_driver(user) -> DriverProfile | None:
    return DriverProfile.objects.filter(user=user).first()


class DriverRegisterView(APIView):
    permission_classes = [AllowAny]
    authentication_classes = []

    def post(self, request):
        serializer = DriverRegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        profile = serializer.save()
        return success_response(DriverProfileSerializer(profile).data, status=status.HTTP_201_CREATED)


class DriverOffersView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def get(self, request):
        driver = _get_driver(request.user)
        if not driver:
            return success_response([])
        if driver.status != DriverProfile.Status.ONLINE:
            return success_response([])
        orders = DriverAssignmentService.available_offers(driver=driver)
        return success_response(
            DriverOrderSerializer(orders, many=True, context={"offer": True}).data
        )


class DriverClaimOrderView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def post(self, request, order_id):
        driver = _get_driver(request.user)
        if not driver:
            return success_response({"detail": "Driver profile not found"}, status=status.HTTP_404_NOT_FOUND)
        try:
            order = DriverAssignmentService.claim_order(order_id=order_id, driver=driver)
        except ValueError as exc:
            return success_response({"detail": str(exc)}, status=status.HTTP_409_CONFLICT)
        return success_response(DriverOrderSerializer(order, context={"assigned": True}).data)


class DriverAcceptOrderView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def post(self, request, order_id):
        driver = _get_driver(request.user)
        if not driver:
            return success_response({"detail": "Driver profile not found"}, status=status.HTTP_404_NOT_FOUND)
        order = Order.objects.filter(id=order_id, driver=driver).first()
        if not order:
            return success_response({"detail": "Order not found"}, status=status.HTTP_404_NOT_FOUND)
        if order.status not in (Order.Status.DRIVER_ASSIGNED, Order.Status.READY):
            return success_response({"detail": "Order cannot be accepted"}, status=status.HTTP_400_BAD_REQUEST)
        try:
            if order.status == Order.Status.READY and order.driver_id is None:
                order = DriverAssignmentService.claim_order(order_id=order_id, driver=driver)
            else:
                OrderService.update_status(
                    order,
                    Order.Status.DRIVER_ACCEPTED,
                    user=request.user,
                    note="Driver accepted",
                    enforce_driver=True,
                )
        except ValueError as exc:
            return success_response({"detail": str(exc)}, status=status.HTTP_400_BAD_REQUEST)
        order.refresh_from_db()
        return success_response(DriverOrderSerializer(order, context={"assigned": True}).data)


class DriverUpdateOrderStatusView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def post(self, request, order_id):
        driver = _get_driver(request.user)
        if not driver:
            return success_response({"detail": "Driver profile not found"}, status=status.HTTP_404_NOT_FOUND)
        order = (
            Order.objects.filter(id=order_id, driver=driver)
            .select_related("restaurant", "customer__user")
            .prefetch_related("items")
            .first()
        )
        if not order:
            return success_response({"detail": "Order not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = DriverStatusUpdateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        try:
            order = OrderService.update_status(
                order,
                data["status"],
                user=request.user,
                note=data.get("note") or "",
                enforce_driver=True,
                delivery_pin=data.get("delivery_pin") or "",
            )
        except ValueError as exc:
            return success_response({"detail": str(exc)}, status=status.HTTP_400_BAD_REQUEST)

        if data["status"] == Order.Status.DELIVERED:
            amount = order.delivery_fee or Decimal("0")
            if amount > 0:
                WalletService.credit(
                    request.user,
                    amount,
                    reference=order.order_number,
                    metadata={"order_id": str(order.id), "type": "delivery_fee"},
                )
            driver.total_deliveries = (driver.total_deliveries or 0) + 1
            driver.save(update_fields=["total_deliveries", "updated_at"])

        order.refresh_from_db()
        return success_response(DriverOrderSerializer(order).data)


class DriverRejectOrderView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def post(self, request, order_id):
        driver = _get_driver(request.user)
        if not driver:
            return success_response({"detail": "Driver profile not found"}, status=status.HTTP_404_NOT_FOUND)
        order = Order.objects.filter(id=order_id, driver=driver).first()
        if not order:
            return success_response({"detail": "Order not found"}, status=status.HTTP_404_NOT_FOUND)
        order.driver = None
        order.save(update_fields=["driver", "updated_at"])
        OrderService.update_status(order, Order.Status.READY, user=request.user, note="Driver rejected")
        DriverAssignmentService.auto_assign(order)
        order.refresh_from_db()
        return success_response(DriverOrderSerializer(order).data)


class DriverCurrentOrderView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def get(self, request):
        driver = _get_driver(request.user)
        if not driver:
            return success_response(None)
        active_statuses = [
            Order.Status.DRIVER_ASSIGNED,
            Order.Status.DRIVER_ACCEPTED,
            Order.Status.ARRIVED_AT_RESTAURANT,
            Order.Status.PICKED_UP,
            Order.Status.ON_THE_WAY,
            Order.Status.ARRIVED_AT_CUSTOMER,
        ]
        order = (
            Order.objects.filter(driver=driver, status__in=active_statuses)
            .select_related("restaurant", "customer__user")
            .order_by("-created_at")
            .first()
        )
        if not order:
            return success_response(None)
        return success_response(DriverOrderSerializer(order).data)


class DriverHistoryView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def get(self, request):
        driver = _get_driver(request.user)
        if not driver:
            return success_response([])
        qs = (
            Order.objects.filter(driver=driver)
            .exclude(
                status__in=[
                    Order.Status.DRIVER_ASSIGNED,
                    Order.Status.PICKED_UP,
                    Order.Status.ON_THE_WAY,
                ]
            )
            .select_related("restaurant", "customer__user")
            .order_by("-created_at")[:100]
        )
        return success_response(DriverOrderSerializer(qs, many=True).data)


class DriverGPSView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def post(self, request):
        driver = _get_driver(request.user)
        if not driver:
            return success_response({"detail": "Driver profile not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = GPSUpdateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        order = None
        if data.get("order_id"):
            order = Order.objects.filter(id=data["order_id"], driver=driver).first()
        DriverAssignmentService.update_gps(
            driver,
            latitude=data["lat"],
            longitude=data["lng"],
            speed=data.get("speed"),
            heading=data.get("heading"),
            order=order,
        )
        return success_response(
            {
                "lat": str(data["lat"]),
                "lng": str(data["lng"]),
                "order_id": str(order.id) if order else None,
            }
        )


class DriverAvailabilityView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def post(self, request):
        driver = _get_driver(request.user)
        if not driver:
            return success_response({"detail": "Driver profile not found"}, status=status.HTTP_404_NOT_FOUND)
        if driver.status in (DriverProfile.Status.PENDING, DriverProfile.Status.REJECTED, DriverProfile.Status.SUSPENDED):
            return success_response(
                {"detail": f"Cannot change availability while status is {driver.status}"},
                status=status.HTTP_400_BAD_REQUEST,
            )
        serializer = AvailabilitySerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        if serializer.validated_data["status"] == "online":
            driver.set_online()
        else:
            driver.set_offline()
        return success_response(DriverProfileSerializer(driver).data)


class DriverWalletView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def get(self, request):
        wallet, _ = Wallet.objects.get_or_create(user=request.user)
        return success_response(WalletSerializer(wallet).data)


class DriverWithdrawView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def post(self, request):
        serializer = WithdrawSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            withdrawal = WalletService.request_withdrawal(request.user, **serializer.validated_data)
        except ValueError as exc:
            return success_response({"detail": str(exc)}, status=status.HTTP_400_BAD_REQUEST)
        return success_response(WithdrawalRequestSerializer(withdrawal).data, status=status.HTTP_201_CREATED)


class DriverNotificationsView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def get(self, request):
        qs = Notification.objects.filter(user=request.user).order_by("-created_at")[:50]
        data = [
            {
                "id": str(n.id),
                "title": n.title,
                "body": n.body,
                "data": n.data,
                "is_read": n.is_read,
                "created_at": n.created_at,
            }
            for n in qs
        ]
        return success_response(data)


class DriverRatingsView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def get(self, request):
        driver = _get_driver(request.user)
        if not driver:
            return success_response({"rating": 0, "rating_count": 0, "reviews": []})
        reviews = DriverReview.objects.filter(driver=driver).select_related("customer__user")[:50]
        return success_response(
            {
                "rating": driver.rating,
                "rating_count": driver.rating_count,
                "reviews": DriverReviewSerializer(reviews, many=True).data,
            }
        )


class DriverMeView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsDriver]

    def get(self, request):
        driver = _get_driver(request.user)
        if not driver:
            return success_response(None, status=status.HTTP_404_NOT_FOUND)
        return success_response(DriverProfileSerializer(driver).data)


class AssignDriverView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsBusinessOwner]

    def post(self, request, order_id):
        order = Order.objects.select_related("restaurant", "driver").filter(id=order_id).first()
        if not order:
            return success_response({"detail": "Order not found"}, status=status.HTTP_404_NOT_FOUND)
        if request.user.role_code != "super_admin" and order.restaurant.owner_id != request.user.id:
            return success_response({"detail": "Forbidden"}, status=status.HTTP_403_FORBIDDEN)
        if order.status not in (Order.Status.READY, Order.Status.PREPARING, Order.Status.ACCEPTED):
            return success_response(
                {"detail": "Order is not ready for driver assignment"},
                status=status.HTTP_400_BAD_REQUEST,
            )
        driver = DriverAssignmentService.auto_assign(order)
        if not driver:
            return success_response({"detail": "No available drivers nearby"}, status=status.HTTP_404_NOT_FOUND)
        order.refresh_from_db()
        return success_response(
            {
                "order": DriverOrderSerializer(order).data,
                "driver": DriverProfileSerializer(driver).data,
            }
        )
