from django.conf import settings
from rest_framework import status, viewsets
from rest_framework.decorators import action
from rest_framework.exceptions import PermissionDenied, ValidationError
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsBusinessOwner, IsCustomer
from apps.cart.models import Cart
from apps.common.mixins import SuccessResponseMixin
from apps.common.responses import success_response
from apps.orders.api.v1.serializers import (
    CancelOrderSerializer,
    CheckoutSerializer,
    OrderListSerializer,
    OrderSerializer,
    UpdateOrderStatusSerializer,
)
from apps.orders.models import Order
from apps.orders.services import CUSTOMER_CANCELLABLE, OrderService
from apps.payments.services import PaymentError, PaymentService


class CheckoutView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def post(self, request):
        serializer = CheckoutSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        customer = getattr(request.user, "customer_profile", None)
        if customer is None:
            raise ValidationError({"detail": "Customer profile required."})

        data = serializer.validated_data
        notes = data.get("notes") or ""
        if notes:
            Cart.objects.filter(customer=customer).update(notes=notes)

        try:
            order, payment = OrderService.place_order(
                customer=customer,
                payment_method=data["payment_method"],
                scheduled_for=data.get("scheduled_for"),
                customer_lat=data.get("lat"),
                customer_lng=data.get("lng"),
                address_id=data.get("address_id"),
            )
        except Cart.DoesNotExist as exc:
            raise ValidationError({"detail": "Cart not found."}) from exc
        except ValueError as exc:
            raise ValidationError({"detail": str(exc)}) from exc

        payment_error = None
        if PaymentService.is_online(payment.method):
            try:
                payment = PaymentService.start_checkout(payment)
            except PaymentError as exc:
                # Order stays "awaiting_payment"; the app can retry via /payments/initiate/.
                payment_error = str(exc)

        order.refresh_from_db()
        payload = OrderSerializer(order, context={"request": request}).data
        payload["checkout_url"] = payment.checkout_url or None
        payload["payment_error"] = payment_error
        payload["payment_timeout_minutes"] = settings.PAYMENT_TIMEOUT_MINUTES
        return success_response(payload, status=status.HTTP_201_CREATED)


class OrderViewSet(SuccessResponseMixin, viewsets.ReadOnlyModelViewSet):
    permission_classes = [IsAuthenticatedAndActive]
    lookup_field = "pk"
    filterset_fields = ("status", "restaurant")
    ordering_fields = ("created_at", "total_amount", "status")
    ordering = ("-created_at",)

    def get_queryset(self):
        user = self.request.user
        qs = Order.objects.select_related("restaurant", "customer__user", "driver").prefetch_related(
            "items", "status_history", "payment"
        )
        role = getattr(user, "role_code", None)
        if role == "super_admin":
            return qs
        if role == "business_owner":
            # Restaurants never see orders that are still waiting for online payment.
            return qs.filter(restaurant__owner=user).exclude(status=Order.Status.AWAITING_PAYMENT)
        if role == "customer":
            return qs.filter(customer__user=user)
        return qs.none()

    def get_serializer_class(self):
        # Restaurants need line items and customer details on their order board.
        if self.action == "list" and getattr(self.request.user, "role_code", None) != "business_owner":
            return OrderListSerializer
        return OrderSerializer

    def _can_manage_as_business(self, order):
        user = self.request.user
        role = getattr(user, "role_code", None)
        if role == "super_admin":
            return True
        return role == "business_owner" and order.restaurant.owner_id == user.id

    def _can_manage_as_customer(self, order):
        user = self.request.user
        role = getattr(user, "role_code", None)
        if role == "super_admin":
            return True
        return role == "customer" and order.customer.user_id == user.id

    @action(
        detail=True,
        methods=["post"],
        url_path="cancel",
        permission_classes=[IsAuthenticatedAndActive],
    )
    def cancel(self, request, pk=None):
        order = self.get_object()
        if not (self._can_manage_as_customer(order) or self._can_manage_as_business(order)):
            raise PermissionDenied("You cannot cancel this order.")

        serializer = CancelOrderSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        if order.status not in CUSTOMER_CANCELLABLE:
            raise ValidationError(
                {"detail": f"Order in status '{order.status}' cannot be cancelled."}
            )

        try:
            order = OrderService.update_status(
                order,
                Order.Status.CANCELLED,
                user=request.user,
                note=serializer.validated_data.get("reason") or "Cancelled by customer",
            )
        except ValueError as exc:
            raise ValidationError({"detail": str(exc)}) from exc
        order.refresh_from_db()
        return success_response(OrderSerializer(order, context={"request": request}).data)

    @action(detail=True, methods=["post"], url_path="reorder")
    def reorder(self, request, pk=None):
        """Put the items of a previous order back into the cart ("Order again")."""
        from apps.cart.models import CartItem

        order = self.get_object()
        if not self._can_manage_as_customer(order):
            raise PermissionDenied("Only the customer can reorder.")
        cart, _ = Cart.objects.get_or_create(customer=order.customer)
        cart.items.all().delete()
        cart.restaurant = order.restaurant
        cart.coupon_code = ""
        cart.save(update_fields=["restaurant", "coupon_code", "updated_at"])
        skipped = []
        for item in order.items.select_related("food"):
            food = item.food
            if food.is_deleted or not food.is_available:
                skipped.append(item.food_name)
                continue
            CartItem.objects.create(
                cart=cart,
                food=food,
                quantity=item.quantity,
                unit_price=food.effective_price,
                customizations=item.customizations,
            )
        return success_response({"cart_id": str(cart.id), "skipped": skipped})

    @action(
        detail=True,
        methods=["post"],
        url_path="status",
        permission_classes=[IsAuthenticatedAndActive, IsBusinessOwner],
    )
    def update_status(self, request, pk=None):
        order = self.get_object()
        if not self._can_manage_as_business(order):
            raise PermissionDenied("You can only update orders for your restaurants.")

        serializer = UpdateOrderStatusSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        note = serializer.validated_data.get("note") or ""
        new_status = serializer.validated_data["status"]
        try:
            order = OrderService.update_status(
                order,
                new_status,
                user=request.user,
                note=note,
                enforce_business=True,
            )
        except ValueError as exc:
            raise ValidationError({"detail": str(exc)}) from exc
        order.refresh_from_db()
        return success_response(OrderSerializer(order, context={"request": request}).data)
