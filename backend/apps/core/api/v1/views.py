from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsSuperAdmin
from apps.common.responses import success_response
from apps.core.api.v1.serializers import (
    AppSettingPublicSerializer,
    AppSettingSerializer,
    is_sensitive_key,
)
from apps.core.models import AppSetting


class PublicSettingsView(APIView):
    permission_classes = [AllowAny]

    def get(self, request):
        qs = AppSetting.objects.all()
        public = [s for s in qs if not is_sensitive_key(s.key)]
        key = request.query_params.get("key")
        if key:
            public = [s for s in public if s.key == key]
            if not public:
                return success_response(None, status=status.HTTP_404_NOT_FOUND)
            return success_response(AppSettingPublicSerializer(public[0]).data)
        return success_response(AppSettingPublicSerializer(public, many=True).data)


class AdminSettingsListCreateView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsSuperAdmin]

    def get(self, request):
        qs = AppSetting.objects.all().order_by("key")
        return success_response(AppSettingSerializer(qs, many=True).data)

    def post(self, request):
        serializer = AppSettingSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        setting = serializer.save()
        return success_response(AppSettingSerializer(setting).data, status=status.HTTP_201_CREATED)


class AdminSettingsDetailView(APIView):
    permission_classes = [IsAuthenticatedAndActive, IsSuperAdmin]

    def get_object(self, pk):
        return AppSetting.objects.filter(pk=pk).first()

    def get(self, request, pk):
        setting = self.get_object(pk)
        if not setting:
            return success_response(None, status=status.HTTP_404_NOT_FOUND)
        return success_response(AppSettingSerializer(setting).data)

    def patch(self, request, pk):
        setting = self.get_object(pk)
        if not setting:
            return success_response(None, status=status.HTTP_404_NOT_FOUND)
        serializer = AppSettingSerializer(setting, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)

    def put(self, request, pk):
        return self.patch(request, pk)

    def delete(self, request, pk):
        setting = self.get_object(pk)
        if not setting:
            return success_response(None, status=status.HTTP_404_NOT_FOUND)
        setting.delete()
        return success_response({"deleted": True})
