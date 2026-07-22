from django.urls import path

from apps.support.api.v1.views import TicketDetailView, TicketListCreateView, TicketMessageCreateView

urlpatterns = [
    path("tickets/", TicketListCreateView.as_view(), name="support-ticket-list"),
    path("tickets/<uuid:ticket_id>/", TicketDetailView.as_view(), name="support-ticket-detail"),
    path(
        "tickets/<uuid:ticket_id>/messages/",
        TicketMessageCreateView.as_view(),
        name="support-ticket-messages",
    ),
]
