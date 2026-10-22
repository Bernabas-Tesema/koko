import uuid

from django.contrib.auth.models import AbstractBaseUser, PermissionsMixin
from django.db import models
from django.utils import timezone

from apps.common.models import SoftDeleteModel, TimeStampedModel
from apps.users.managers import UserManager


class Role(TimeStampedModel):
    class Code(models.TextChoices):
        SUPER_ADMIN = "super_admin", "Super Admin"
        BUSINESS_OWNER = "business_owner", "Business Owner"
        DELIVERY_DRIVER = "delivery_driver", "Delivery Driver"
        CUSTOMER = "customer", "Customer"

    code = models.CharField(max_length=32, choices=Code.choices, unique=True)
    name = models.CharField(max_length=64)
    description = models.TextField(blank=True)

    def __str__(self):
        return self.name


class Permission(TimeStampedModel):
    codename = models.CharField(max_length=100, unique=True)
    name = models.CharField(max_length=150)
    roles = models.ManyToManyField(Role, related_name="permissions", blank=True)

    def __str__(self):
        return self.codename


class User(AbstractBaseUser, PermissionsMixin, SoftDeleteModel):
    class Status(models.TextChoices):
        ACTIVE = "active", "Active"
        PENDING = "pending", "Pending"
        SUSPENDED = "suspended", "Suspended"
        REJECTED = "rejected", "Rejected"

    email = models.EmailField(unique=True, null=True, blank=True)
    phone = models.CharField(max_length=32, unique=True)
    full_name = models.CharField(max_length=150)
    role = models.ForeignKey(Role, on_delete=models.PROTECT, related_name="users")
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.PENDING)
    profile_photo = models.ImageField(upload_to="users/photos/", blank=True, null=True)
    language = models.CharField(max_length=8, default="en")
    is_staff = models.BooleanField(default=False)
    is_active = models.BooleanField(default=True)
    phone_verified = models.BooleanField(default=False)
    email_verified = models.BooleanField(default=False)
    # Admin-created restaurant/driver accounts activate via OTP then set password.
    admin_issued = models.BooleanField(default=False)
    last_login_at = models.DateTimeField(null=True, blank=True)

    @property
    def needs_password_setup(self) -> bool:
        return self.admin_issued and not self.has_usable_password()

    referral_code = models.CharField(max_length=20, unique=True, blank=True)
    referred_by = models.ForeignKey(
        "self", null=True, blank=True, on_delete=models.SET_NULL, related_name="referrals"
    )

    objects = UserManager()

    USERNAME_FIELD = "phone"
    REQUIRED_FIELDS = ["full_name"]

    class Meta:
        indexes = [
            models.Index(fields=["phone"]),
            models.Index(fields=["email"]),
            models.Index(fields=["role", "status"]),
        ]

    def __str__(self):
        return f"{self.full_name} ({self.phone})"

    def save(self, *args, **kwargs):
        if not self.referral_code:
            self.referral_code = uuid.uuid4().hex[:8].upper()
        return super().save(*args, **kwargs)

    @property
    def role_code(self):
        return self.role.code if self.role_id else None


class CustomerProfile(SoftDeleteModel):
    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name="customer_profile")
    default_city = models.CharField(max_length=100, default="Arba Minch")
    date_of_birth = models.DateField(null=True, blank=True)
    gender = models.CharField(max_length=20, blank=True)

    def __str__(self):
        return self.user.full_name


class BusinessProfile(SoftDeleteModel):
    class BusinessType(models.TextChoices):
        RESTAURANT = "restaurant", "Restaurant"
        CAFE = "cafe", "Cafe"
        BAKERY = "bakery", "Bakery"
        FAST_FOOD = "fast_food", "Fast Food"
        COFFEE_SHOP = "coffee_shop", "Coffee Shop"

    class ApprovalStatus(models.TextChoices):
        PENDING = "pending", "Pending"
        APPROVED = "approved", "Approved"
        REJECTED = "rejected", "Rejected"
        SUSPENDED = "suspended", "Suspended"

    user = models.OneToOneField(User, on_delete=models.CASCADE, related_name="business_profile")
    business_name = models.CharField(max_length=200)
    owner_name = models.CharField(max_length=150)
    business_type = models.CharField(max_length=32, choices=BusinessType.choices)
    business_license = models.FileField(upload_to="business/licenses/", blank=True, null=True)
    tin_number = models.CharField(max_length=64, blank=True, default="")
    logo = models.ImageField(upload_to="business/logos/", blank=True, null=True)
    cover_image = models.ImageField(upload_to="business/covers/", blank=True, null=True)
    address = models.CharField(max_length=255)
    latitude = models.DecimalField(max_digits=9, decimal_places=6)
    longitude = models.DecimalField(max_digits=9, decimal_places=6)
    delivery_radius_km = models.DecimalField(max_digits=6, decimal_places=2, default=5)
    approval_status = models.CharField(
        max_length=20, choices=ApprovalStatus.choices, default=ApprovalStatus.PENDING
    )
    rejection_reason = models.TextField(blank=True)
    approved_at = models.DateTimeField(null=True, blank=True)

    def approve(self):
        self.approval_status = self.ApprovalStatus.APPROVED
        self.approved_at = timezone.now()
        self.user.status = User.Status.ACTIVE
        self.user.save(update_fields=["status", "updated_at"])
        self.save()


class CustomerAddress(SoftDeleteModel):
    class Label(models.TextChoices):
        HOME = "home", "Home"
        WORK = "work", "Work"
        OTHER = "other", "Other"

    customer = models.ForeignKey(CustomerProfile, on_delete=models.CASCADE, related_name="addresses")
    label = models.CharField(max_length=20, choices=Label.choices, default=Label.HOME)
    address_line = models.CharField(max_length=255)
    landmark = models.CharField(max_length=150, blank=True)
    latitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    longitude = models.DecimalField(max_digits=9, decimal_places=6, null=True, blank=True)
    is_default = models.BooleanField(default=False)


class FavoriteRestaurant(TimeStampedModel):
    customer = models.ForeignKey(CustomerProfile, on_delete=models.CASCADE, related_name="favorite_restaurants")
    restaurant = models.ForeignKey("restaurants.Restaurant", on_delete=models.CASCADE, related_name="favorited_by")

    class Meta:
        unique_together = ("customer", "restaurant")


class FavoriteFood(TimeStampedModel):
    customer = models.ForeignKey(CustomerProfile, on_delete=models.CASCADE, related_name="favorite_foods")
    food = models.ForeignKey("foods.FoodItem", on_delete=models.CASCADE, related_name="favorited_by")

    class Meta:
        unique_together = ("customer", "food")


class DeviceToken(TimeStampedModel):
    user = models.ForeignKey(User, on_delete=models.CASCADE, related_name="device_tokens")
    token = models.CharField(max_length=512, unique=True)
    platform = models.CharField(max_length=20, default="android")
    is_active = models.BooleanField(default=True)
