from rest_framework import serializers

from apps.support.models import SupportTicket, TicketMessage


class TicketMessageSerializer(serializers.ModelSerializer):
    sender_name = serializers.CharField(source="sender.full_name", read_only=True)

    class Meta:
        model = TicketMessage
        fields = ("id", "ticket", "sender", "sender_name", "message", "attachment", "created_at")
        read_only_fields = ("id", "sender", "ticket", "created_at")


class SupportTicketSerializer(serializers.ModelSerializer):
    messages = TicketMessageSerializer(many=True, read_only=True)

    class Meta:
        model = SupportTicket
        fields = (
            "id",
            "subject",
            "description",
            "status",
            "priority",
            "order",
            "assigned_to",
            "messages",
            "created_at",
            "updated_at",
        )
        read_only_fields = ("id", "status", "assigned_to", "created_at", "updated_at")


class SupportTicketCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = SupportTicket
        fields = ("subject", "description", "priority", "order")


class TicketMessageCreateSerializer(serializers.ModelSerializer):
    class Meta:
        model = TicketMessage
        fields = ("message", "attachment")
