from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers

from apps.authentication.models import OTPVerification
from apps.common.phone import normalize_ethiopian_phone
from apps.users.models import User


class RegisterCustomerSerializer(serializers.Serializer):
    full_name = serializers.CharField(max_length=150)
    phone = serializers.CharField(max_length=32)
    password = serializers.CharField(write_only=True, min_length=8)
    email = serializers.EmailField(required=False, allow_blank=True, allow_null=True)
    referral_code = serializers.CharField(required=False, allow_blank=True, max_length=20)

    def validate_phone(self, value):
        try:
            phone = normalize_ethiopian_phone(value)
        except ValueError as exc:
            raise serializers.ValidationError(str(exc)) from exc
        if User.objects.filter(phone=phone).exists():
            raise serializers.ValidationError("A user with this phone already exists.")
        return phone

    def validate_email(self, value):
        if not value:
            return None
        email = value.strip().lower()
        if User.objects.filter(email=email).exists():
            raise serializers.ValidationError("A user with this email already exists.")
        return email

    def validate_password(self, value):
        validate_password(value)
        return value


class LoginSerializer(serializers.Serializer):
    phone = serializers.CharField(max_length=32)
    password = serializers.CharField(write_only=True)


class OTPVerifySerializer(serializers.Serializer):
    phone = serializers.CharField(max_length=32)
    code = serializers.CharField(max_length=8)
    purpose = serializers.ChoiceField(choices=OTPVerification.Purpose.choices)


class OTPResendSerializer(serializers.Serializer):
    phone = serializers.CharField(max_length=32)
    purpose = serializers.ChoiceField(choices=OTPVerification.Purpose.choices)


class ForgotPasswordSerializer(serializers.Serializer):
    phone = serializers.CharField(max_length=32)

    def validate_phone(self, value):
        try:
            phone = normalize_ethiopian_phone(value)
        except ValueError as exc:
            raise serializers.ValidationError(str(exc)) from exc
        if not User.objects.filter(phone=phone).exists():
            raise serializers.ValidationError("No account found with this phone number.")
        return phone


class ResetPasswordSerializer(serializers.Serializer):
    phone = serializers.CharField(max_length=32)
    code = serializers.CharField(max_length=8)
    new_password = serializers.CharField(write_only=True, min_length=8)

    def validate_new_password(self, value):
        validate_password(value)
        return value


class ActivatePasswordSerializer(serializers.Serializer):
    """Set first password after admin-issued account OTP verification."""

    phone = serializers.CharField(max_length=32)
    password = serializers.CharField(write_only=True, min_length=8)

    def validate_password(self, value):
        validate_password(value)
        return value


class RefreshSerializer(serializers.Serializer):
    refresh = serializers.CharField()


class LogoutSerializer(serializers.Serializer):
    refresh = serializers.CharField(required=False, allow_blank=True)
