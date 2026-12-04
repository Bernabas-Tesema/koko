import hashlib
import secrets
from datetime import timedelta
from decimal import Decimal

from django.conf import settings
from django.contrib.auth import authenticate
from django.db import transaction
from django.utils import timezone
from rest_framework_simplejwt.tokens import RefreshToken

from apps.authentication.models import OTPVerification, RefreshTokenRecord
from apps.authentication.services.sms import send_otp_sms
from apps.common.models import AuditLog
from apps.common.phone import normalize_ethiopian_phone
from apps.drivers.models import DriverProfile
from apps.payments.models import Wallet
from apps.restaurants.models import Restaurant
from apps.users.models import BusinessProfile, CustomerProfile, Role, User

# Flutter client role codes (UserRole.apiCode) vs DB Role.Code
_CLIENT_ROLE = {
    Role.Code.SUPER_ADMIN: "admin",
    Role.Code.BUSINESS_OWNER: "business_owner",
    Role.Code.DELIVERY_DRIVER: "delivery_driver",
    Role.Code.CUSTOMER: "customer",
}


def _hash_token(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


def _user_payload(user: User) -> dict:
    return {
        "id": str(user.id),
        "full_name": user.full_name,
        "phone": user.phone,
        "email": user.email,
        "role": _CLIENT_ROLE.get(user.role_code, user.role_code),
        "role_code": user.role_code,
        "status": user.status,
        "phone_verified": user.phone_verified,
        "admin_issued": user.admin_issued,
        "needs_password_setup": user.needs_password_setup,
        "language": getattr(user, "language", "en") or "en",
    }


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
            "user": _user_payload(user),
        }

    @staticmethod
    def create_otp(phone: str, purpose: str) -> OTPVerification:
        phone = normalize_ethiopian_phone(phone)
        cooldown = getattr(settings, "OTP_RESEND_COOLDOWN_SECONDS", 60)
        recent = (
            OTPVerification.objects.filter(phone=phone, purpose=purpose)
            .order_by("-created_at")
            .first()
        )
        if recent and (timezone.now() - recent.created_at).total_seconds() < cooldown:
            raise ValueError(f"Wait {cooldown} seconds before requesting another OTP")

        hourly = OTPVerification.objects.filter(
            phone=phone,
            purpose=purpose,
            created_at__gte=timezone.now() - timedelta(hours=1),
        ).count()
        if hourly >= getattr(settings, "OTP_MAX_SEND_PER_HOUR", 5):
            raise ValueError("Too many OTP requests. Try again later")

        code = f"{secrets.randbelow(10**6):06d}"
        OTPVerification.objects.filter(phone=phone, purpose=purpose, is_used=False).update(is_used=True)
        otp = OTPVerification.objects.create(
            phone=phone,
            code=code,
            purpose=purpose,
            expires_at=timezone.now() + timedelta(minutes=settings.OTP_EXPIRY_MINUTES),
        )
        send_otp_sms(phone, code)
        return otp

    @staticmethod
    def verify_otp(phone: str, code: str, purpose: str) -> OTPVerification:
        phone = normalize_ethiopian_phone(phone)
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
    def request_activation_otp(phone: str) -> OTPVerification:
        phone = normalize_ethiopian_phone(phone)
        user = User.objects.filter(phone=phone).first()
        if not user or not user.admin_issued:
            raise ValueError("No admin-issued account found for this phone")
        if user.has_usable_password() and user.phone_verified:
            raise ValueError("Account already activated. Please login.")
        return AuthService.create_otp(phone, OTPVerification.Purpose.ACTIVATE_ACCOUNT)

    @staticmethod
    @transaction.atomic
    def set_password_after_activation(*, phone: str, password: str) -> User:
        phone = normalize_ethiopian_phone(phone)
        user = User.objects.select_for_update().filter(phone=phone).first()
        if not user:
            raise ValueError("Account not found")
        if not user.admin_issued:
            raise ValueError("This account does not use activation")
        if not user.phone_verified:
            raise ValueError("Verify OTP before setting a password")
        if user.has_usable_password():
            raise ValueError("Password already set. Please login.")
        user.set_password(password)
        user.status = User.Status.ACTIVE
        user.save(update_fields=["password", "status", "updated_at"])
        return user

    @staticmethod
    @transaction.atomic
    def register_customer(*, full_name, phone, password, email=None, referral_code=None):
        phone = normalize_ethiopian_phone(phone)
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
        AuthService.create_otp(phone, OTPVerification.Purpose.REGISTER)
        return user

    @staticmethod
    @transaction.atomic
    def register_business(*, data, password):
        phone = normalize_ethiopian_phone(data["phone"])
        role, _ = Role.objects.get_or_create(
            code=Role.Code.BUSINESS_OWNER, defaults={"name": "Business Owner"}
        )
        user = User.objects.create_user(
            phone=phone,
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
            business_license=data.get("business_license"),
            tin_number=data.get("tin_number") or "",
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
    @transaction.atomic
    def issue_business_account(*, data, send_otp: bool = True):
        """Admin creates restaurant owner with no password; user activates via OTP."""
        phone = normalize_ethiopian_phone(data["phone"])
        if User.objects.filter(phone=phone).exists():
            raise ValueError("A user with this phone already exists")

        role, _ = Role.objects.get_or_create(
            code=Role.Code.BUSINESS_OWNER, defaults={"name": "Business Owner"}
        )
        owner_name = data["owner_name"]
        business_name = data["business_name"]
        latitude = data.get("latitude", Decimal("6.026600"))
        longitude = data.get("longitude", Decimal("37.552300"))
        address = data.get("address") or "Arba Minch"
        city = data.get("city") or "Arba Minch"

        user = User.objects.create_user(
            phone=phone,
            password=None,
            full_name=owner_name,
            email=data.get("email") or None,
            role=role,
            status=User.Status.PENDING,
            admin_issued=True,
            phone_verified=False,
        )
        profile = BusinessProfile.objects.create(
            user=user,
            business_name=business_name,
            owner_name=owner_name,
            business_type=data.get("business_type", BusinessProfile.BusinessType.RESTAURANT),
            tin_number=data.get("tin_number") or "",
            address=address,
            latitude=latitude,
            longitude=longitude,
            delivery_radius_km=data.get("delivery_radius_km", Decimal("5")),
            approval_status=BusinessProfile.ApprovalStatus.PENDING,
        )
        Restaurant.objects.create(
            owner=user,
            business_profile=profile,
            name=business_name,
            phone=phone,
            address=address,
            city=city,
            latitude=latitude,
            longitude=longitude,
            delivery_radius_km=profile.delivery_radius_km,
            is_open=False,
            is_active=False,
        )
        Wallet.objects.create(user=user)

        otp = None
        if send_otp:
            otp = AuthService.create_otp(phone, OTPVerification.Purpose.ACTIVATE_ACCOUNT)

        AuditLog.objects.create(
            actor=data.get("issued_by"),
            action="admin_issue_business",
            resource_type="business_profile",
            resource_id=str(profile.id),
        )
        return user, profile, otp

    @staticmethod
    @transaction.atomic
    def issue_driver_account(*, data, send_otp: bool = True):
        """Admin creates driver with no password; user activates via OTP."""
        phone = normalize_ethiopian_phone(data["phone"])
        if User.objects.filter(phone=phone).exists():
            raise ValueError("A user with this phone already exists")

        role, _ = Role.objects.get_or_create(
            code=Role.Code.DELIVERY_DRIVER, defaults={"name": "Delivery Driver"}
        )
        full_name = data["full_name"]
        user = User.objects.create_user(
            phone=phone,
            password=None,
            full_name=full_name,
            email=data.get("email") or None,
            role=role,
            status=User.Status.PENDING,
            admin_issued=True,
            phone_verified=False,
        )
        profile = DriverProfile.objects.create(
            user=user,
            national_id=data.get("national_id") or "",
            vehicle_type=data.get("vehicle_type", DriverProfile.VehicleType.MOTORCYCLE),
            plate_number=data.get("plate_number") or "PENDING",
            emergency_contact_name=data.get("emergency_contact_name") or full_name,
            emergency_contact_phone=data.get("emergency_contact_phone") or phone,
            status=DriverProfile.Status.PENDING,
        )
        Wallet.objects.get_or_create(user=user)

        otp = None
        if send_otp:
            otp = AuthService.create_otp(phone, OTPVerification.Purpose.ACTIVATE_ACCOUNT)

        AuditLog.objects.create(
            actor=data.get("issued_by"),
            action="admin_issue_driver",
            resource_type="driver_profile",
            resource_id=str(profile.id),
        )
        return user, profile, otp

    @staticmethod
    def login(phone: str, password: str, request=None):
        phone = normalize_ethiopian_phone(phone)
        user = User.objects.filter(phone=phone).first()
        if user and user.admin_issued and not user.has_usable_password():
            raise ValueError("Activate your account first. Use Activate account.")
        user_auth = authenticate(username=phone, password=password)
        if not user_auth:
            raise ValueError("Invalid credentials")
        if user_auth.status == User.Status.SUSPENDED:
            raise ValueError("Account suspended")
        return AuthService.issue_tokens(user_auth, request=request)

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
