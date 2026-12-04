from decimal import Decimal

from django.db import transaction
from rest_framework import serializers

from apps.drivers.models import DriverProfile
from apps.orders.models import Order
from apps.payments.models import Wallet, WithdrawalRequest
from apps.reviews.models import DriverReview
from apps.users.models import Role, User


class DriverRegisterSerializer(serializers.Serializer):
    full_name = serializers.CharField(max_length=150)
    phone = serializers.CharField(max_length=32)
    password = serializers.CharField(write_only=True, min_length=6)
    email = serializers.EmailField(required=False, allow_blank=True)
    national_id = serializers.CharField(max_length=64)
    vehicle_type = serializers.ChoiceField(choices=DriverProfile.VehicleType.choices)
    plate_number = serializers.CharField(max_length=32)
    emergency_contact_name = serializers.CharField(max_length=150)
    emergency_contact_phone = serializers.CharField(max_length=32)
    driving_license = serializers.FileField()
    photo = serializers.ImageField(required=False, allow_null=True)
    vehicle_photo = serializers.ImageField(required=False, allow_null=True)
    insurance = serializers.FileField(required=False, allow_null=True)

    def validate_phone(self, value):
        if User.objects.filter(phone=value).exists():
            raise serializers.ValidationError("Phone already registered")
        return value

    @transaction.atomic
    def create(self, validated_data):
        password = validated_data.pop("password")
        photo = validated_data.pop("photo", None)
        vehicle_photo = validated_data.pop("vehicle_photo", None)
        insurance = validated_data.pop("insurance", None)
        driving_license = validated_data.pop("driving_license")
        role, _ = Role.objects.get_or_create(
            code=Role.Code.DELIVERY_DRIVER, defaults={"name": "Delivery Driver"}
        )
        user = User.objects.create_user(
            phone=validated_data["phone"],
            password=password,
            full_name=validated_data["full_name"],
            email=validated_data.get("email") or None,
            role=role,
            status=User.Status.PENDING,
        )
        profile = DriverProfile.objects.create(
            user=user,
            national_id=validated_data["national_id"],
            vehicle_type=validated_data["vehicle_type"],
            plate_number=validated_data["plate_number"],
            emergency_contact_name=validated_data["emergency_contact_name"],
            emergency_contact_phone=validated_data["emergency_contact_phone"],
            driving_license=driving_license,
            photo=photo,
            vehicle_photo=vehicle_photo,
            insurance=insurance,
            status=DriverProfile.Status.PENDING,
        )
        Wallet.objects.get_or_create(user=user)
        return profile


class DriverProfileSerializer(serializers.ModelSerializer):
    full_name = serializers.CharField(source="user.full_name", read_only=True)
    phone = serializers.CharField(source="user.phone", read_only=True)
    email = serializers.EmailField(source="user.email", read_only=True)
    user_status = serializers.CharField(source="user.status", read_only=True)

    class Meta:
        model = DriverProfile
        fields = (
            "id",
            "full_name",
            "phone",
            "email",
            "user_status",
            "photo",
            "vehicle_type",
            "plate_number",
            "status",
            "rating",
            "rating_count",
            "current_latitude",
            "current_longitude",
            "last_location_at",
            "total_deliveries",
            "approved_at",
            "rejection_reason",
            "created_at",
        )


class DriverOrderItemBriefSerializer(serializers.Serializer):
    food_name = serializers.CharField()
    quantity = serializers.IntegerField()


class DriverOrderSerializer(serializers.ModelSerializer):
    restaurant_name = serializers.CharField(source="restaurant.name", read_only=True)
    restaurant_address = serializers.CharField(source="restaurant.address", read_only=True)
    restaurant_phone = serializers.CharField(source="restaurant.phone", read_only=True, default="")
    restaurant_latitude = serializers.DecimalField(
        source="restaurant.latitude", max_digits=9, decimal_places=6, read_only=True
    )
    restaurant_longitude = serializers.DecimalField(
        source="restaurant.longitude", max_digits=9, decimal_places=6, read_only=True
    )
    customer_name = serializers.SerializerMethodField()
    customer_phone = serializers.SerializerMethodField()
    delivery_address = serializers.SerializerMethodField()
    driver_compensation = serializers.DecimalField(
        source="delivery_fee", max_digits=12, decimal_places=2, read_only=True
    )
    requires_delivery_pin = serializers.SerializerMethodField()
    items = serializers.SerializerMethodField()
    payment_method = serializers.SerializerMethodField()
    cash_to_collect = serializers.SerializerMethodField()
    estimated_distance_km = serializers.SerializerMethodField()
    estimated_minutes = serializers.SerializerMethodField()

    class Meta:
        model = Order
        fields = (
            "id",
            "order_number",
            "status",
            "restaurant_name",
            "restaurant_address",
            "restaurant_phone",
            "restaurant_latitude",
            "restaurant_longitude",
            "customer_name",
            "customer_phone",
            "delivery_address",
            "delivery_latitude",
            "delivery_longitude",
            "total_amount",
            "delivery_fee",
            "driver_compensation",
            "notes",
            "requires_delivery_pin",
            "payment_method",
            "cash_to_collect",
            "estimated_distance_km",
            "estimated_minutes",
            "items",
            "picked_up_at",
            "delivered_at",
            "created_at",
        )

    def get_payment_method(self, obj):
        payment = getattr(obj, "payment", None)
        return payment.method if payment else "cod"

    def get_cash_to_collect(self, obj):
        """Cash orders: the courier collects the full total at the door."""
        return str(obj.total_amount) if self.get_payment_method(obj) == "cod" else "0"

    def get_estimated_distance_km(self, obj):
        from apps.cart.services import haversine_km

        try:
            return round(
                haversine_km(
                    float(obj.restaurant.latitude),
                    float(obj.restaurant.longitude),
                    float(obj.delivery_latitude),
                    float(obj.delivery_longitude),
                ),
                1,
            )
        except (TypeError, ValueError):
            return None

    def get_estimated_minutes(self, obj):
        km = self.get_estimated_distance_km(obj)
        # ~20 km/h city riding + 5 min hand-off.
        return int(km * 3 + 5) if km is not None else None

    def _reveal_customer(self, obj: Order) -> bool:
        return obj.status in {
            Order.Status.PICKED_UP,
            Order.Status.ON_THE_WAY,
            Order.Status.ARRIVED_AT_CUSTOMER,
            Order.Status.DELIVERED,
        }

    def get_customer_name(self, obj):
        if self.context.get("offer"):
            return ""
        if not self._reveal_customer(obj) and not self.context.get("assigned"):
            return ""
        return obj.customer.user.full_name

    def get_customer_phone(self, obj):
        if self.context.get("offer") or not self._reveal_customer(obj):
            return ""
        return obj.customer.user.phone

    def get_delivery_address(self, obj):
        if self.context.get("offer"):
            # Area-level only before claim
            parts = (obj.delivery_address or "").split(",")
            return (parts[-1].strip() if parts else "Arba Minch") + " · delivery area"
        return obj.delivery_address

    def get_requires_delivery_pin(self, obj):
        return bool(obj.delivery_pin)

    def get_items(self, obj):
        return [{"food_name": i.food_name, "quantity": i.quantity} for i in obj.items.all()]


class DriverStatusUpdateSerializer(serializers.Serializer):
    status = serializers.ChoiceField(
        choices=[
            Order.Status.DRIVER_ACCEPTED,
            Order.Status.ARRIVED_AT_RESTAURANT,
            Order.Status.PICKED_UP,
            Order.Status.ON_THE_WAY,
            Order.Status.ARRIVED_AT_CUSTOMER,
            Order.Status.DELIVERED,
            Order.Status.CANCELLED,
        ]
    )
    note = serializers.CharField(required=False, allow_blank=True, default="")
    delivery_pin = serializers.CharField(required=False, allow_blank=True, default="")


class GPSUpdateSerializer(serializers.Serializer):
    lat = serializers.DecimalField(max_digits=9, decimal_places=6)
    lng = serializers.DecimalField(max_digits=9, decimal_places=6)
    speed = serializers.FloatField(required=False, allow_null=True)
    heading = serializers.FloatField(required=False, allow_null=True)
    order_id = serializers.UUIDField(required=False, allow_null=True)


class AvailabilitySerializer(serializers.Serializer):
    status = serializers.ChoiceField(choices=["online", "offline"])


class WithdrawSerializer(serializers.Serializer):
    amount = serializers.DecimalField(max_digits=12, decimal_places=2, min_value=Decimal("1"))
    account_name = serializers.CharField(max_length=150)
    account_number = serializers.CharField(max_length=64)
    bank_name = serializers.CharField(max_length=100)
    note = serializers.CharField(required=False, allow_blank=True, default="")


class WalletSerializer(serializers.ModelSerializer):
    class Meta:
        model = Wallet
        fields = ("id", "balance", "currency", "is_locked", "updated_at")


class WithdrawalRequestSerializer(serializers.ModelSerializer):
    class Meta:
        model = WithdrawalRequest
        fields = (
            "id",
            "amount",
            "account_name",
            "account_number",
            "bank_name",
            "status",
            "note",
            "created_at",
        )


class DriverReviewSerializer(serializers.ModelSerializer):
    customer_name = serializers.CharField(source="customer.user.full_name", read_only=True)

    class Meta:
        model = DriverReview
        fields = ("id", "rating", "comment", "customer_name", "created_at")
