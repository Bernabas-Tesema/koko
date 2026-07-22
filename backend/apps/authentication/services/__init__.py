import hashlib
import secrets
from datetime import timedelta

from django.conf import settings
from django.contrib.auth import authenticate
from django.db import transaction
from django.utils import timezone
from rest_framework_simplejwt.tokens import RefreshToken

from apps.authentication.models import OTPVerification, RefreshTokenRecord
from apps.common.models import AuditLog
from apps.payments.models import Wallet
from apps.users.models import BusinessProfile, CustomerProfile, Role, User


def _hash_token(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


class AuthService:
    @staticmethod
    def issue_tokens(user: User, request=None) -> dict:
        refresh = RefreshToken.for_user(user)
        access = refresh.access_token
        RefreshTokenRecord.objects.create(
            user=user,
            jti=str(refresh["jti"]),
            token_hash=_hash_token(str(refresh)),
            expires_at=timezone.now() + timedelta(days=settings.SIMPLE_JWT["REFRESH_TOKEN_LIFETIME"].days),
            user_agent=getattr(request, "user_agent", ""),
            ip_address=getattr(request, "client_ip", None),
        )
        user.last_login_at = timezone.now()
        user.save(update_fields=["last_login_at", "updated_at"])
        return {
            "access": str(access),
            "refresh": str(refresh),
            "token_type": "Bearer",
            "user": {
                "id": str(user.id),
                "full_name": user.full_name,
                "phone": user.phone,
                "email": user.email,
                "role": user.role_code,
                "status": user.status,
            },
        }

    @staticmethod
    def create_otp(phone: str, purpose: str) -> OTPVerification:
        code = f"{secrets.randbelow(10**6):06d}"
        OTPVerification.objects.filter(phone=phone, purpose=purpose, is_used=False).update(is_used=True)
        return OTPVerification.objects.create(
            phone=phone,
            code=code,
            purpose=purpose,
            expires_at=timezone.now() + timedelta(minutes=settings.OTP_EXPIRY_MINUTES),
        )

    @staticmethod
    def verify_otp(phone: str, code: str, purpose: str) -> OTPVerification:
        otp = (
            OTPVerification.objects.filter(phone=phone, purpose=purpose, is_used=False)
            .order_by("-created_at")
            .first()
        )
        if not otp:
            raise ValueError("OTP not found")
        if otp.is_expired:
            raise ValueError("OTP expired")
        if otp.attempts >= 5:
            raise ValueError("Too many attempts")
        if otp.code != code:
            otp.attempts += 1
            otp.save(update_fields=["attempts", "updated_at"])
            raise ValueError("Invalid OTP")
        otp.is_used = True
        otp.save(update_fields=["is_used", "updated_at"])
        return otp

    @staticmethod
    @transaction.atomic
    def register_customer(*, full_name, phone, password, email=None, referral_code=None):
        role, _ = Role.objects.get_or_create(code=Role.Code.CUSTOMER, defaults={"name": "Customer"})
        referred_by = None
        if referral_code:
            referred_by = User.objects.filter(referral_code=referral_code).first()
        user = User.objects.create_user(
            phone=phone,
            password=password,
            full_name=full_name,
            email=email or None,
            role=role,
            status=User.Status.ACTIVE,
            referred_by=referred_by,
        )
        CustomerProfile.objects.create(user=user)
        Wallet.objects.create(user=user)
        AuthService.create_otp(phone, OTPVerification.Purpose.VERIFY_PHONE)
        return user

    @staticmethod
    @transaction.atomic
    def register_business(*, data, password):
        role, _ = Role.objects.get_or_create(
            code=Role.Code.BUSINESS_OWNER, defaults={"name": "Business Owner"}
        )
        user = User.objects.create_user(
            phone=data["phone"],
            password=password,
            full_name=data["owner_name"],
            email=data.get("email"),
            role=role,
            status=User.Status.PENDING,
        )
        profile = BusinessProfile.objects.create(
            user=user,
            business_name=data["business_name"],
            owner_name=data["owner_name"],
            business_type=data["business_type"],
            business_license=data["business_license"],
            tin_number=data["tin_number"],
            logo=data.get("logo"),
            cover_image=data.get("cover_image"),
            address=data["address"],
            latitude=data["latitude"],
            longitude=data["longitude"],
            delivery_radius_km=data.get("delivery_radius_km", 5),
        )
        Wallet.objects.create(user=user)
        return user, profile

    @staticmethod
    def login(phone: str, password: str, request=None):
        user = authenticate(username=phone, password=password)
        if not user:
            raise ValueError("Invalid credentials")
        if user.status == User.Status.SUSPENDED:
            raise ValueError("Account suspended")
        return AuthService.issue_tokens(user, request=request)

    @staticmethod
    def logout(user, refresh_token: str | None = None):
        if refresh_token:
            try:
                token = RefreshToken(refresh_token)
                jti = str(token["jti"])
                RefreshTokenRecord.objects.filter(user=user, jti=jti, revoked_at__isnull=True).update(
                    revoked_at=timezone.now()
                )
                token.blacklist()
            except Exception:
                pass
        AuditLog.objects.create(actor=user, action="logout", resource_type="user", resource_id=str(user.id))

