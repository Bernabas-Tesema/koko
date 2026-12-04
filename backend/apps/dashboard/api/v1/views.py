from django.conf import settings
from django.db import transaction
from django.db.models import Count, Sum
from django.utils import timezone
from rest_framework import status
from rest_framework.views import APIView

from apps.authentication.permissions import IsAuthenticatedAndActive, IsSuperAdmin
from apps.authentication.services import AuthService
from apps.categories.models import Category
from apps.common.responses import success_response
from apps.core.models import AppSetting
from apps.dashboard.api.v1.serializers import (
    AdminBusinessSerializer,
    AdminCategorySerializer,
    AdminCitySerializer,
    AdminCouponSerializer,
    AdminCustomerSerializer,
    AdminDeliveryFeeRuleSerializer,
    AdminDriverSerializer,
    AdminOrderSerializer,
    AdminPaymentSerializer,
    AdminPromotionSerializer,
    AdminRestaurantSerializer,
    AdminSettingSerializer,
    AdminUserSerializer,
    BroadcastSerializer,
    IssueBusinessSerializer,
    IssueDriverSerializer,
    RejectSerializer,
    SuspendSerializer,
)
from apps.drivers.models import DriverProfile
from apps.notifications.models import BroadcastNotification, Notification
from apps.notifications.services import NotificationService
from apps.orders.models import Order
from apps.payments.models import Payment
from apps.restaurants.models import City, Coupon, DeliveryFeeRule, Promotion, Restaurant
from apps.users.models import BusinessProfile, CustomerProfile, Role, User


class AdminPermissionMixin:
    permission_classes = [IsAuthenticatedAndActive, IsSuperAdmin]


def _error(message, status_code=status.HTTP_400_BAD_REQUEST):
    from rest_framework.response import Response

    return Response(
        {"success": False, "errors": {"detail": message}, "status_code": status_code},
        status=status_code,
    )


def _attach_debug_otp(payload: dict, otp) -> dict:
    """Expose OTP in DEBUG or console SMS mode (local/dev only)."""
    if otp is None:
        return payload
    if settings.DEBUG or getattr(settings, "SMS_PROVIDER", "console") == "console":
        payload["debug_code"] = otp.code
    return payload


class IssueBusinessView(AdminPermissionMixin, APIView):
    """Create restaurant owner account (no password); sends activation OTP."""

    def post(self, request):
        serializer = IssueBusinessSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = dict(serializer.validated_data)
        send_otp = data.pop("send_otp", True)
        data["issued_by"] = request.user
        try:
            user, profile, otp = AuthService.issue_business_account(data=data, send_otp=send_otp)
        except ValueError as exc:
            return _error(str(exc))
        payload = _attach_debug_otp(
            {
                "business": AdminBusinessSerializer(profile).data,
                "user": AdminUserSerializer(user).data,
                "message": "Restaurant account issued. Owner must verify OTP and set a password.",
            },
            otp,
        )
        return success_response(payload, status=status.HTTP_201_CREATED)


class IssueDriverView(AdminPermissionMixin, APIView):
    """Create driver account (no password); sends activation OTP."""

    def post(self, request):
        serializer = IssueDriverSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = dict(serializer.validated_data)
        send_otp = data.pop("send_otp", True)
        data["issued_by"] = request.user
        try:
            user, profile, otp = AuthService.issue_driver_account(data=data, send_otp=send_otp)
        except ValueError as exc:
            return _error(str(exc))
        payload = _attach_debug_otp(
            {
                "driver": AdminDriverSerializer(profile).data,
                "user": AdminUserSerializer(user).data,
                "message": "Driver account issued. Driver must verify OTP and set a password.",
            },
            otp,
        )
        return success_response(payload, status=status.HTTP_201_CREATED)


class ResendActivationView(AdminPermissionMixin, APIView):
    def post(self, request, user_id):
        user = User.objects.filter(id=user_id).first()
        if not user:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        try:
            otp = AuthService.request_activation_otp(user.phone)
        except ValueError as exc:
            return _error(str(exc))
        payload = _attach_debug_otp(
            {"message": "Activation OTP sent.", "phone": user.phone},
            otp,
        )
        return success_response(payload)


class ApproveBusinessView(AdminPermissionMixin, APIView):
    def post(self, request, business_id):
        profile = BusinessProfile.objects.select_related("user").filter(id=business_id).first()
        if not profile:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        profile.approve()
        return success_response(AdminBusinessSerializer(profile).data)


class RejectBusinessView(AdminPermissionMixin, APIView):
    def post(self, request, business_id):
        profile = BusinessProfile.objects.select_related("user").filter(id=business_id).first()
        if not profile:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = RejectSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        profile.approval_status = BusinessProfile.ApprovalStatus.REJECTED
        profile.rejection_reason = serializer.validated_data.get("reason", "")
        profile.user.status = User.Status.REJECTED
        profile.user.save(update_fields=["status", "updated_at"])
        profile.save()
        return success_response(AdminBusinessSerializer(profile).data)


class ApproveDriverView(AdminPermissionMixin, APIView):
    def post(self, request, driver_id):
        driver = DriverProfile.objects.select_related("user").filter(id=driver_id).first()
        if not driver:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        driver.approve()
        return success_response(AdminDriverSerializer(driver).data)


class RejectDriverView(AdminPermissionMixin, APIView):
    def post(self, request, driver_id):
        driver = DriverProfile.objects.select_related("user").filter(id=driver_id).first()
        if not driver:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = RejectSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        driver.status = DriverProfile.Status.REJECTED
        driver.rejection_reason = serializer.validated_data.get("reason", "")
        driver.user.status = User.Status.REJECTED
        driver.user.save(update_fields=["status", "updated_at"])
        driver.save()
        return success_response(AdminDriverSerializer(driver).data)


class SuspendUserView(AdminPermissionMixin, APIView):
    def post(self, request, user_id):
        user = User.objects.filter(id=user_id).first()
        if not user:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = SuspendSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user.status = User.Status.SUSPENDED
        user.is_active = False
        user.save(update_fields=["status", "is_active", "updated_at"])
        if hasattr(user, "driver_profile"):
            user.driver_profile.status = DriverProfile.Status.SUSPENDED
            user.driver_profile.save(update_fields=["status", "updated_at"])
        if hasattr(user, "business_profile"):
            user.business_profile.approval_status = BusinessProfile.ApprovalStatus.SUSPENDED
            user.business_profile.save(update_fields=["approval_status", "updated_at"])
        return success_response(AdminUserSerializer(user).data)


class AdminCustomerListView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = CustomerProfile.objects.select_related("user", "user__role").order_by("-created_at")[:200]
        return success_response(AdminCustomerSerializer(qs, many=True).data)


class AdminBusinessListView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = BusinessProfile.objects.select_related("user", "user__role").order_by("-created_at")
        status_filter = request.query_params.get("status")
        if status_filter:
            qs = qs.filter(approval_status=status_filter)
        return success_response(AdminBusinessSerializer(qs[:200], many=True).data)


class AdminDriverListView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = DriverProfile.objects.select_related("user", "user__role").order_by("-created_at")
        status_filter = request.query_params.get("status")
        if status_filter:
            qs = qs.filter(status=status_filter)
        return success_response(AdminDriverSerializer(qs[:200], many=True).data)


class AdminRestaurantListView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = Restaurant.objects.all().order_by("-created_at")[:200]
        return success_response(AdminRestaurantSerializer(qs, many=True).data)

    def patch(self, request, pk=None):
        restaurant_id = pk or request.data.get("id")
        restaurant = Restaurant.objects.filter(id=restaurant_id).first()
        if not restaurant:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        for field in ("is_featured", "is_active", "is_open"):
            if field in request.data:
                setattr(restaurant, field, request.data[field])
        restaurant.save()
        return success_response(AdminRestaurantSerializer(restaurant).data)


class AdminRestaurantDetailView(AdminPermissionMixin, APIView):
    def patch(self, request, restaurant_id):
        restaurant = Restaurant.objects.filter(id=restaurant_id).first()
        if not restaurant:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        for field in ("is_featured", "is_active", "is_open", "name", "city"):
            if field in request.data:
                setattr(restaurant, field, request.data[field])
        restaurant.save()
        return success_response(AdminRestaurantSerializer(restaurant).data)

    def delete(self, request, restaurant_id):
        restaurant = Restaurant.objects.filter(id=restaurant_id).first()
        if not restaurant:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        restaurant.delete()
        return success_response({"deleted": True})


class AdminOrderListView(AdminPermissionMixin, APIView):
    def get(self, request):
        from django.db.models import Q

        qs = Order.objects.select_related(
            "customer__user", "restaurant", "driver__user", "payment"
        ).order_by("-created_at")
        status_filter = request.query_params.get("status")
        if status_filter == "active":
            from apps.orders.services import ACTIVE_STATUSES

            qs = qs.filter(status__in=ACTIVE_STATUSES)
        elif status_filter:
            qs = qs.filter(status=status_filter)
        search = (request.query_params.get("search") or "").strip()
        if search:
            qs = qs.filter(
                Q(order_number__icontains=search)
                | Q(customer__user__full_name__icontains=search)
                | Q(customer__user__phone__icontains=search)
                | Q(restaurant__name__icontains=search)
            )
        if request.query_params.get("restaurant"):
            qs = qs.filter(restaurant_id=request.query_params["restaurant"])
        return success_response(AdminOrderSerializer(qs[:300], many=True).data)


class AdminOrderDetailView(AdminPermissionMixin, APIView):
    def get(self, request, order_id):
        order = Order.objects.filter(id=order_id).first()
        if not order:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        from apps.orders.api.v1.serializers import OrderSerializer

        data = OrderSerializer(order, context={"request": request}).data
        data.update(AdminOrderSerializer(order).data)
        return success_response(data)

    def patch(self, request, order_id):
        from apps.orders.services import OrderService

        order = Order.objects.filter(id=order_id).first()
        if not order:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        new_status = request.data.get("status")
        if new_status:
            if new_status not in Order.Status.values:
                return _error("Unknown status")
            try:
                order = OrderService.update_status(
                    order, new_status, user=request.user, note=request.data.get("note", ""), cancelled_by="admin"
                )
            except ValueError as exc:
                return _error(str(exc))
        order.refresh_from_db()
        return success_response(AdminOrderSerializer(order).data)


class AdminPaymentListView(AdminPermissionMixin, APIView):
    def get(self, request):
        qs = Payment.objects.select_related("order__customer__user").order_by("-created_at")
        for key in ("status", "method"):
            if request.query_params.get(key):
                qs = qs.filter(**{key: request.query_params[key]})
        qs = qs[:300]
        return success_response(AdminPaymentSerializer(qs, many=True).data)


class AdminCategoryListCreateView(AdminPermissionMixin, APIView):
    def get(self, request):
        return success_response(AdminCategorySerializer(Category.objects.all(), many=True).data)

    def post(self, request):
        serializer = AdminCategorySerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data, status=status.HTTP_201_CREATED)


class AdminCategoryDetailView(AdminPermissionMixin, APIView):
    def patch(self, request, category_id):
        category = Category.objects.filter(id=category_id).first()
        if not category:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = AdminCategorySerializer(category, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)

    def delete(self, request, category_id):
        category = Category.objects.filter(id=category_id).first()
        if not category:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        category.delete()
        return success_response({"deleted": True})


class AdminCouponListCreateView(AdminPermissionMixin, APIView):
    def get(self, request):
        return success_response(AdminCouponSerializer(Coupon.objects.all()[:200], many=True).data)

    def post(self, request):
        serializer = AdminCouponSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data, status=status.HTTP_201_CREATED)


class AdminCouponDetailView(AdminPermissionMixin, APIView):
    def patch(self, request, coupon_id):
        coupon = Coupon.objects.filter(id=coupon_id).first()
        if not coupon:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = AdminCouponSerializer(coupon, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)

    def delete(self, request, coupon_id):
        coupon = Coupon.objects.filter(id=coupon_id).first()
        if not coupon:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        coupon.delete()
        return success_response({"deleted": True})


class AdminPromotionListCreateView(AdminPermissionMixin, APIView):
    def get(self, request):
        return success_response(AdminPromotionSerializer(Promotion.objects.all()[:200], many=True).data)

    def post(self, request):
        serializer = AdminPromotionSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data, status=status.HTTP_201_CREATED)


class AdminPromotionDetailView(AdminPermissionMixin, APIView):
    def patch(self, request, promotion_id):
        promo = Promotion.objects.filter(id=promotion_id).first()
        if not promo:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = AdminPromotionSerializer(promo, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)

    def delete(self, request, promotion_id):
        promo = Promotion.objects.filter(id=promotion_id).first()
        if not promo:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        promo.delete()
        return success_response({"deleted": True})


class AdminCityListCreateView(AdminPermissionMixin, APIView):
    def get(self, request):
        return success_response(AdminCitySerializer(City.objects.all(), many=True).data)

    def post(self, request):
        serializer = AdminCitySerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data, status=status.HTTP_201_CREATED)


class AdminCityDetailView(AdminPermissionMixin, APIView):
    def patch(self, request, city_id):
        city = City.objects.filter(id=city_id).first()
        if not city:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = AdminCitySerializer(city, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)

    def delete(self, request, city_id):
        city = City.objects.filter(id=city_id).first()
        if not city:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        city.delete()
        return success_response({"deleted": True})


class AdminDeliveryFeeListCreateView(AdminPermissionMixin, APIView):
    def get(self, request):
        return success_response(AdminDeliveryFeeRuleSerializer(DeliveryFeeRule.objects.all(), many=True).data)

    def post(self, request):
        serializer = AdminDeliveryFeeRuleSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data, status=status.HTTP_201_CREATED)


class AdminDeliveryFeeDetailView(AdminPermissionMixin, APIView):
    def patch(self, request, rule_id):
        rule = DeliveryFeeRule.objects.filter(id=rule_id).first()
        if not rule:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = AdminDeliveryFeeRuleSerializer(rule, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)

    def delete(self, request, rule_id):
        rule = DeliveryFeeRule.objects.filter(id=rule_id).first()
        if not rule:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        rule.delete()
        return success_response({"deleted": True})


class AdminSettingsListCreateView(AdminPermissionMixin, APIView):
    def get(self, request):
        return success_response(AdminSettingSerializer(AppSetting.objects.all(), many=True).data)

    def post(self, request):
        serializer = AdminSettingSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data, status=status.HTTP_201_CREATED)


class AdminSettingsDetailView(AdminPermissionMixin, APIView):
    def patch(self, request, setting_id):
        setting = AppSetting.objects.filter(id=setting_id).first()
        if not setting:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        serializer = AdminSettingSerializer(setting, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return success_response(serializer.data)

    def delete(self, request, setting_id):
        setting = AppSetting.objects.filter(id=setting_id).first()
        if not setting:
            return success_response({"detail": "Not found"}, status=status.HTTP_404_NOT_FOUND)
        setting.delete()
        return success_response({"deleted": True})


class AdminBroadcastView(AdminPermissionMixin, APIView):
    @transaction.atomic
    def post(self, request):
        serializer = BroadcastSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        audience = data["audience"]
        users_qs = User.objects.filter(is_active=True, is_deleted=False)
        role_map = {
            Notification.Audience.CUSTOMER: Role.Code.CUSTOMER,
            Notification.Audience.BUSINESS: Role.Code.BUSINESS_OWNER,
            Notification.Audience.DRIVER: Role.Code.DELIVERY_DRIVER,
            Notification.Audience.ADMIN: Role.Code.SUPER_ADMIN,
        }
        if audience != Notification.Audience.ALL:
            role_code = role_map.get(audience)
            if role_code:
                users_qs = users_qs.filter(role__code=role_code)
        users = list(users_qs[:5000])
        broadcast = BroadcastNotification.objects.create(
            title=data["title"],
            body=data["body"],
            audience=audience,
            created_by=request.user,
            data=data.get("data") or {},
            sent_count=len(users),
        )
        for user in users:
            NotificationService.notify_user(
                user,
                title=data["title"],
                body=data["body"],
                data=data.get("data") or {},
                audience=audience if audience != Notification.Audience.ALL else "customer",
            )
        return success_response(
            {
                "id": str(broadcast.id),
                "sent_count": broadcast.sent_count,
                "audience": broadcast.audience,
            },
            status=status.HTTP_201_CREATED,
        )


class AdminReportsView(AdminPermissionMixin, APIView):
    def get(self, request):
        """Stub/summary reports for admin dashboard."""
        return success_response(
            {
                "orders": {
                    "total": Order.objects.count(),
                    "by_status": list(
                        Order.objects.values("status").annotate(count=Count("id")).order_by("status")
                    ),
                },
                "payments": {
                    "total": Payment.objects.count(),
                    "revenue": str(
                        Payment.objects.filter(status=Payment.Status.PAID).aggregate(t=Sum("amount"))["t"]
                        or 0
                    ),
                },
                "users": {
                    "customers": CustomerProfile.objects.count(),
                    "businesses": BusinessProfile.objects.count(),
                    "drivers": DriverProfile.objects.count(),
                },
                "restaurants": Restaurant.objects.count(),
                "generated_at": timezone.now().isoformat(),
            }
        )
