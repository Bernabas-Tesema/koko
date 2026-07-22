from rest_framework import status
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsCustomer
from apps.common.responses import success_response
from apps.orders.models import Order
from apps.payments.api.v1.serializers import (
    PaymentInitiateSerializer,
    PaymentSerializer,
    ReceiptSerializer,
    TransactionSerializer,
)
from apps.payments.models import Payment, Transaction
from apps.payments.services import PaymentService


class PaymentInitiateView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsCustomer]

    def post(self, request):
        serializer = PaymentInitiateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        order = (
            Order.objects.select_related("customer__user", "payment")
            .filter(id=serializer.validated_data["order_id"])
            .first()
        )
        if not order:
            return success_response({"detail": "Order not found"}, status=status.HTTP_404_NOT_FOUND)
        if request.user.role_code != "super_admin" and order.customer.user_id != request.user.id:
            return success_response({"detail": "Forbidden"}, status=status.HTTP_403_FORBIDDEN)
        try:
            payment = PaymentService.initiate(order=order, method=serializer.validated_data["method"])
        except ValueError as exc:
            return success_response({"detail": str(exc)}, status=status.HTTP_400_BAD_REQUEST)
        return success_response(PaymentSerializer(payment).data, status=status.HTTP_201_CREATED)


class PaymentStatusView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def get(self, request, payment_id):
        payment = Payment.objects.select_related("order__customer__user").filter(id=payment_id).first()
        if not payment:
            return success_response({"detail": "Payment not found"}, status=status.HTTP_404_NOT_FOUND)
        if not self._can_view(request.user, payment):
            return success_response({"detail": "Forbidden"}, status=status.HTTP_403_FORBIDDEN)
        return success_response(PaymentSerializer(payment).data)

    @staticmethod
    def _can_view(user, payment):
        if user.role_code == "super_admin":
            return True
        return payment.order.customer.user_id == user.id


class TransactionListView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def get(self, request):
        qs = Transaction.objects.filter(user=request.user).order_by("-created_at")
        if request.user.role_code == "super_admin" and request.query_params.get("all") == "1":
            qs = Transaction.objects.all().order_by("-created_at")
        return success_response(TransactionSerializer(qs[:100], many=True).data)


class PaymentReceiptView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def get(self, request, payment_id):
        payment = (
            Payment.objects.select_related("order__customer__user", "order__restaurant")
            .filter(id=payment_id)
            .first()
        )
        if not payment:
            return success_response({"detail": "Payment not found"}, status=status.HTTP_404_NOT_FOUND)
        if request.user.role_code != "super_admin" and payment.order.customer.user_id != request.user.id:
            return success_response({"detail": "Forbidden"}, status=status.HTTP_403_FORBIDDEN)
        return success_response(ReceiptSerializer(payment).data)
