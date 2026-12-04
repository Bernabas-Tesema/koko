from django.conf import settings
from django.contrib.auth import get_user_model
from drf_spectacular.utils import extend_schema
from rest_framework import status
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from rest_framework.throttling import ScopedRateThrottle
from rest_framework.views import APIView
from rest_framework_simplejwt.exceptions import InvalidToken, TokenError
from rest_framework_simplejwt.serializers import TokenRefreshSerializer

from apps.authentication.api.v1.serializers import (
    ActivatePasswordSerializer,
    ForgotPasswordSerializer,
    LoginSerializer,
    LogoutSerializer,
    OTPResendSerializer,
    OTPVerifySerializer,
    RefreshSerializer,
    RegisterCustomerSerializer,
    ResetPasswordSerializer,
)
from apps.common.i18n import SUPPORTED_LANGUAGES
from apps.common.phone import normalize_ethiopian_phone
from apps.authentication.models import OTPVerification
from apps.authentication.permissions import IsAuthenticatedAndActive
from apps.authentication.services import AuthService
from apps.common.responses import success_response

User = get_user_model()


def error_response(message, status_code=status.HTTP_400_BAD_REQUEST):
    return Response(
        {"success": False, "errors": {"detail": message}, "status_code": status_code},
        status=status_code,
    )


class RegisterView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "login"

    @extend_schema(request=RegisterCustomerSerializer, tags=["Auth"])
    def post(self, request):
        serializer = RegisterCustomerSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        user = AuthService.register_customer(
            full_name=data["full_name"],
            phone=data["phone"],
            password=data["password"],
            email=data.get("email"),
            referral_code=data.get("referral_code") or None,
        )
        payload = {
            "id": str(user.id),
            "full_name": user.full_name,
            "phone": user.phone,
            "email": user.email,
            "role": user.role_code,
            "status": user.status,
            "message": "Registration successful. Please verify your phone with the OTP sent.",
        }
        if settings.DEBUG or getattr(settings, "SMS_PROVIDER", "console") == "console":
            otp = (
                OTPVerification.objects.filter(
                    phone=user.phone,
                    purpose=OTPVerification.Purpose.REGISTER,
                )
                .order_by("-created_at")
                .first()
            )
            if otp is not None:
                payload["debug_code"] = otp.code
        return success_response(payload, status=status.HTTP_201_CREATED)


class LoginView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "login"

    @extend_schema(request=LoginSerializer, tags=["Auth"])
    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            tokens = AuthService.login(
                phone=serializer.validated_data["phone"],
                password=serializer.validated_data["password"],
                request=request,
            )
        except ValueError as exc:
            return error_response(str(exc), status.HTTP_401_UNAUTHORIZED)
        return success_response(tokens)


class LogoutView(APIView):
    permission_classes = [IsAuthenticatedAndActive]

    @extend_schema(request=LogoutSerializer, tags=["Auth"])
    def post(self, request):
        serializer = LogoutSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        AuthService.logout(
            request.user,
            refresh_token=serializer.validated_data.get("refresh") or None,
        )
        return success_response({"message": "Logged out successfully."})


class VerifyOTPView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "otp"

    @extend_schema(request=OTPVerifySerializer, tags=["Auth"])
    def post(self, request):
        serializer = OTPVerifySerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        try:
            phone = normalize_ethiopian_phone(data["phone"])
            AuthService.verify_otp(phone, data["code"], data["purpose"])
        except ValueError as exc:
            return error_response(str(exc))

        user = User.objects.filter(phone=phone).first()
        if user and data["purpose"] in {
            OTPVerification.Purpose.VERIFY_PHONE,
            OTPVerification.Purpose.REGISTER,
            OTPVerification.Purpose.ACTIVATE_ACCOUNT,
        }:
            user.phone_verified = True
            user.save(update_fields=["phone_verified", "updated_at"])

        return success_response({"message": "OTP verified successfully.", "phone": phone})


class ResendOTPView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "otp"

    @extend_schema(request=OTPResendSerializer, tags=["Auth"])
    def post(self, request):
        serializer = OTPResendSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        try:
            if data["purpose"] == OTPVerification.Purpose.ACTIVATE_ACCOUNT:
                otp = AuthService.request_activation_otp(data["phone"])
            else:
                otp = AuthService.create_otp(data["phone"], data["purpose"])
            phone = normalize_ethiopian_phone(data["phone"])
        except ValueError as exc:
            return error_response(str(exc))
        payload = {"message": "OTP sent successfully.", "phone": phone}
        if settings.DEBUG or getattr(settings, "SMS_PROVIDER", "console") == "console":
            payload["debug_code"] = otp.code
        return success_response(payload)


class ForgotPasswordView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "otp"

    @extend_schema(request=ForgotPasswordSerializer, tags=["Auth"])
    def post(self, request):
        serializer = ForgotPasswordSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        phone = serializer.validated_data["phone"]
        otp = AuthService.create_otp(phone, OTPVerification.Purpose.RESET_PASSWORD)
        phone = normalize_ethiopian_phone(phone)
        payload = {"message": "Password reset OTP sent.", "phone": phone}
        if settings.DEBUG or getattr(settings, "SMS_PROVIDER", "console") == "console":
            payload["debug_code"] = otp.code
        return success_response(payload)


class ResetPasswordView(APIView):
    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "otp"

    @extend_schema(request=ResetPasswordSerializer, tags=["Auth"])
    def post(self, request):
        serializer = ResetPasswordSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        try:
            phone = normalize_ethiopian_phone(data["phone"])
            AuthService.verify_otp(
                phone,
                data["code"],
                OTPVerification.Purpose.RESET_PASSWORD,
            )
        except ValueError as exc:
            return error_response(str(exc))

        user = User.objects.filter(phone=phone).first()
        if not user:
            return error_response("User not found.")
        user.set_password(data["new_password"])
        user.save(update_fields=["password", "updated_at"])
        return success_response({"message": "Password reset successfully."})


class ActivatePasswordView(APIView):
    """After activate_account OTP is verified, set the first password (Flutter SetPasswordScreen)."""

    permission_classes = [AllowAny]
    throttle_classes = [ScopedRateThrottle]
    throttle_scope = "otp"

    @extend_schema(request=ActivatePasswordSerializer, tags=["Auth"])
    def post(self, request):
        serializer = ActivatePasswordSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        data = serializer.validated_data
        try:
            user = AuthService.set_password_after_activation(
                phone=data["phone"],
                password=data["password"],
            )
        except ValueError as exc:
            return error_response(str(exc))
        return success_response(
            {
                "message": "Password set successfully. You can now login.",
                "phone": user.phone,
                "role": user.role_code,
            }
        )


class RefreshTokenView(APIView):
    permission_classes = [AllowAny]

    @extend_schema(request=RefreshSerializer, tags=["Auth"])
    def post(self, request):
        serializer = RefreshSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        try:
            refresh_serializer = TokenRefreshSerializer(data=serializer.validated_data)
            refresh_serializer.is_valid(raise_exception=True)
        except (TokenError, InvalidToken) as exc:
            detail = getattr(exc, "detail", str(exc))
            return error_response(str(detail), status.HTTP_401_UNAUTHORIZED)
        return success_response(refresh_serializer.validated_data)



class LanguagePreferenceView(APIView):
    """POST {"language": "en" | "am"} — any role. Drives SMS/notification language."""

    permission_classes = [IsAuthenticatedAndActive]

    def post(self, request):
        lang = (request.data.get("language") or "").lower()
        if lang not in SUPPORTED_LANGUAGES:
            return Response(
                {"success": False, "errors": {"language": f"Use one of {', '.join(SUPPORTED_LANGUAGES)}"}},
                status=status.HTTP_400_BAD_REQUEST,
            )
        request.user.language = lang
        request.user.save(update_fields=["language", "updated_at"])
        return Response({"success": True, "data": {"language": lang}})


class MeView(APIView):
    """GET the signed-in user's profile (same shape as the login payload's `user`)."""

    permission_classes = [IsAuthenticatedAndActive]

    def get(self, request):
        from apps.authentication.services import _user_payload

        return success_response(_user_payload(request.user))
