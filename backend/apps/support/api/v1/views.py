from rest_framework import status
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsSuperAdmin
from apps.common.responses import success_response
from apps.support.api.v1.serializers import (
    SupportTicketCreateSerializer,
    SupportTicketSerializer,
    TicketMessageCreateSerializer,
    TicketMessageSerializer,
)
from apps.support.models import SupportTicket, TicketMessage


class TicketListCreateView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def get(self, request):
        if request.user.role_code == "super_admin":
            qs = SupportTicket.objects.all().prefetch_related("messages")
            status_filter = request.query_params.get("status")
            if status_filter:
                qs = qs.filter(status=status_filter)
        else:
            qs = SupportTicket.objects.filter(user=request.user).prefetch_related("messages")
        return success_response(SupportTicketSerializer(qs[:100], many=True).data)

    def post(self, request):
        serializer = SupportTicketCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        ticket = SupportTicket.objects.create(user=request.user, **serializer.validated_data)
        TicketMessage.objects.create(
            ticket=ticket,
            sender=request.user,
            message=ticket.description,
        )
        ticket = SupportTicket.objects.prefetch_related("messages").get(id=ticket.id)
        return success_response(SupportTicketSerializer(ticket).data, status=status.HTTP_201_CREATED)


class TicketDetailView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def _get(self, request, ticket_id):
        ticket = SupportTicket.objects.prefetch_related("messages").filter(id=ticket_id).first()
        if not ticket:
            return None
        if request.user.role_code != "super_admin" and ticket.user_id != request.user.id:
            return False
        return ticket

    def get(self, request, ticket_id):
        ticket = self._get(request, ticket_id)
        if ticket is None:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        if ticket is False:
            return success_response({"detail": "Forbidden"}, status=status.HTTP_403_FORBIDDEN)
        return success_response(SupportTicketSerializer(ticket).data)

    def patch(self, request, ticket_id):
        ticket = self._get(request, ticket_id)
        if ticket is None:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        if ticket is False:
            return success_response({"detail": "Forbidden"}, status=status.HTTP_403_FORBIDDEN)
        allowed = {"priority", "subject", "description"}
        if request.user.role_code == "super_admin":
            allowed |= {"status", "assigned_to"}
        data = {k: v for k, v in request.data.items() if k in allowed}
        serializer = SupportTicketSerializer(ticket, data=data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)

    def delete(self, request, ticket_id):
        ticket = self._get(request, ticket_id)
        if ticket is None:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        if ticket is False:
            return success_response({"detail": "Forbidden"}, status=status.HTTP_403_FORBIDDEN)
        ticket.delete()
        return success_response({"deleted": True})


class TicketMessageCreateView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    def post(self, request, ticket_id):
        ticket = SupportTicket.objects.filter(id=ticket_id).first()
        if not ticket:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        if request.user.role_code != "super_admin" and ticket.user_id != request.user.id:
            return success_response({"detail": "Forbidden"}, status=status.HTTP_403_FORBIDDEN)
        serializer = TicketMessageCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        message = TicketMessage.objects.create(
            ticket=ticket,
            sender=request.user,
            **serializer.validated_data,
        )
        if request.user.role_code == "super_admin" and ticket.status == SupportTicket.Status.OPEN:
            ticket.status = SupportTicket.Status.IN_PROGRESS
            ticket.assigned_to = request.user
            ticket.save(update_fields=["status", "assigned_to", "updated_at"])
        return success_response(TicketMessageSerializer(message).data, status=status.HTTP_201_CREATED)
