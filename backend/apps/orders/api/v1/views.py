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
from apps.orders.services import OrderService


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
            )
        except Cart.DoesNotExist as exc:
            raise ValidationError({"detail": "Cart not found."}) from exc
        except ValueError as exc:
            raise ValidationError({"detail": str(exc)}) from exc

        payload = OrderSerializer(order).data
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
            return qs.filter(restaurant__owner=user)
        if role == "customer":
            return qs.filter(customer__user=user)
        return qs.none()

    def get_serializer_class(self):
        if self.action == "list":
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

        if order.status not in {Order.Status.PENDING, Order.Status.ACCEPTED}:
            raise ValidationError(
                {"detail": f"Order in status '{order.status}' cannot be cancelled."}
            )

        order = OrderService.update_status(
            order,
            Order.Status.CANCELLED,
            user=request.user,
            note=serializer.validated_data.get("reason") or "Cancelled by user",
        )
        return success_response(OrderSerializer(order).data)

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
        return success_response(OrderSerializer(order).data)
