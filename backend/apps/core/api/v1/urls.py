from django.urls import path

from apps.core.api.v1.views import (
    AdminSettingsDetailView,
    AdminSettingsListCreateView,
    PublicSettingsView,
)

urlpatterns = [
    path("", PublicSettingsView.as_view(), name="settings-public"),
    path("admin/", AdminSettingsListCreateView.as_view(), name="settings-admin-list"),
    path("admin/<uuid:pk>/", AdminSettingsDetailView.as_view(), name="settings-admin-detail"),
]
