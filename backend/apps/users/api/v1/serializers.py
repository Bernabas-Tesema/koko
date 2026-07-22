from django.contrib.auth.password_validation import validate_password
from rest_framework import serializers

from apps.users.models import (
    BusinessProfile,
    CustomerAddress,
    CustomerProfile,
    FavoriteFood,
    FavoriteRestaurant,
    User,
)


class UserBriefSerializer(serializers.ModelSerializer):
    role = serializers.CharField(source="role_code", read_only=True)

    class Meta:
        model = User
        fields = (
            "id",
            "full_name",
            "phone",
            "email",
            "role",
            "status",
            "profile_photo",
            "language",
            "phone_verified",
            "referral_code",
        )
        read_only_fields = fields


class CustomerProfileSerializer(serializers.ModelSerializer):
    user = UserBriefSerializer(read_only=True)
    full_name = serializers.CharField(source="user.full_name", required=False)
    email = serializers.EmailField(source="user.email", required=False, allow_null=True, allow_blank=True)
    language = serializers.CharField(source="user.language", required=False)

    class Meta:
        model = CustomerProfile
        fields = (
            "id",
            "user",
            "full_name",
            "email",
            "language",
            "default_city",
            "date_of_birth",
            "gender",
            "created_at",
            "updated_at",
        )
        read_only_fields = ("id", "user", "created_at", "updated_at")

    def update(self, instance, validated_data):
        user_data = validated_data.pop("user", {})
        if user_data:
            user = instance.user
            for attr, value in user_data.items():
                setattr(user, attr, value if value != "" else None)
            user.save()
        return super().update(instance, validated_data)


class ProfilePhotoSerializer(serializers.Serializer):
    profile_photo = serializers.ImageField()


class CustomerAddressSerializer(serializers.ModelSerializer):
    class Meta:
        model = CustomerAddress
        fields = (
            "id",
            "label",
            "address_line",
            "landmark",
            "latitude",
            "longitude",
            "is_default",
            "created_at",
            "updated_at",
        )
        read_only_fields = ("id", "created_at", "updated_at")

    def create(self, validated_data):
        customer = self.context["customer"]
        if validated_data.get("is_default"):
            CustomerAddress.objects.filter(customer=customer, is_default=True).update(is_default=False)
        return CustomerAddress.objects.create(customer=customer, **validated_data)

    def update(self, instance, validated_data):
        if validated_data.get("is_default"):
            CustomerAddress.objects.filter(customer=instance.customer, is_default=True).exclude(
                pk=instance.pk
            ).update(is_default=False)
        return super().update(instance, validated_data)


class RegisterBusinessSerializer(serializers.Serializer):
    phone = serializers.CharField(max_length=32)
    password = serializers.CharField(write_only=True, min_length=8)
    email = serializers.EmailField(required=False, allow_blank=True, allow_null=True)
    business_name = serializers.CharField(max_length=200)
    owner_name = serializers.CharField(max_length=150)
    business_type = serializers.ChoiceField(choices=BusinessProfile.BusinessType.choices)
    business_license = serializers.FileField()
    tin_number = serializers.CharField(max_length=64)
    logo = serializers.ImageField(required=False, allow_null=True)
    cover_image = serializers.ImageField(required=False, allow_null=True)
    address = serializers.CharField(max_length=255)
    latitude = serializers.DecimalField(max_digits=9, decimal_places=6)
    longitude = serializers.DecimalField(max_digits=9, decimal_places=6)
    delivery_radius_km = serializers.DecimalField(
        max_digits=6, decimal_places=2, required=False, default=5
    )

    def validate_phone(self, value):
        phone = value.strip()
        if User.objects.filter(phone=phone).exists():
            raise serializers.ValidationError("A user with this phone already exists.")
        return phone

    def validate_password(self, value):
        validate_password(value)
        return value

    def validate_email(self, value):
        if not value:
            return None
        email = value.strip().lower()
        if User.objects.filter(email=email).exists():
            raise serializers.ValidationError("A user with this email already exists.")
        return email


class BusinessProfileSerializer(serializers.ModelSerializer):
    user = UserBriefSerializer(read_only=True)
    owner_name = serializers.CharField(required=False)
    email = serializers.EmailField(source="user.email", required=False, allow_null=True, allow_blank=True)
    language = serializers.CharField(source="user.language", required=False)

    class Meta:
        model = BusinessProfile
        fields = (
            "id",
            "user",
            "business_name",
            "owner_name",
            "email",
            "language",
            "business_type",
            "business_license",
            "tin_number",
            "logo",
            "cover_image",
            "address",
            "latitude",
            "longitude",
            "delivery_radius_km",
            "approval_status",
            "rejection_reason",
            "approved_at",
            "created_at",
            "updated_at",
        )
        read_only_fields = (
            "id",
            "user",
            "business_license",
            "approval_status",
            "rejection_reason",
            "approved_at",
            "created_at",
            "updated_at",
        )

    def update(self, instance, validated_data):
        user_data = validated_data.pop("user", {})
        if "owner_name" in validated_data:
            instance.user.full_name = validated_data["owner_name"]
            instance.user.save(update_fields=["full_name", "updated_at"])
        if user_data:
            user = instance.user
            for attr, value in user_data.items():
                setattr(user, attr, value if value != "" else None)
            user.save()
        return super().update(instance, validated_data)


class OwnerRestaurantSerializer(serializers.Serializer):
    id = serializers.UUIDField()
    name = serializers.CharField()
    is_open = serializers.BooleanField()
    is_active = serializers.BooleanField()
    city = serializers.CharField()
    rating = serializers.DecimalField(max_digits=3, decimal_places=2)


class FavoriteRestaurantSerializer(serializers.ModelSerializer):
    restaurant_id = serializers.UUIDField(write_only=True)
    restaurant = serializers.SerializerMethodField(read_only=True)

    class Meta:
        model = FavoriteRestaurant
        fields = ("id", "restaurant_id", "restaurant", "created_at")
        read_only_fields = ("id", "restaurant", "created_at")

    def get_restaurant(self, obj):
        r = obj.restaurant
        return {
            "id": str(r.id),
            "name": r.name,
            "logo": r.logo.url if r.logo else None,
            "city": r.city,
            "rating": str(r.rating),
            "is_open": r.is_open,
        }

    def validate_restaurant_id(self, value):
        from apps.restaurants.models import Restaurant

        if not Restaurant.objects.filter(pk=value).exists():
            raise serializers.ValidationError("Restaurant not found.")
        return value

    def create(self, validated_data):
        customer = self.context["customer"]
        restaurant_id = validated_data["restaurant_id"]
        favorite, _ = FavoriteRestaurant.objects.get_or_create(
            customer=customer,
            restaurant_id=restaurant_id,
        )
        return favorite


class FavoriteFoodSerializer(serializers.ModelSerializer):
    food_id = serializers.UUIDField(write_only=True)
    food = serializers.SerializerMethodField(read_only=True)

    class Meta:
        model = FavoriteFood
        fields = ("id", "food_id", "food", "created_at")
        read_only_fields = ("id", "food", "created_at")

    def get_food(self, obj):
        f = obj.food
        return {
            "id": str(f.id),
            "name": f.name,
            "price": str(f.price),
            "discount_price": str(f.discount_price) if f.discount_price is not None else None,
            "restaurant_id": str(f.restaurant_id),
            "is_available": f.is_available,
        }

    def validate_food_id(self, value):
        from apps.foods.models import FoodItem

        if not FoodItem.objects.filter(pk=value).exists():
            raise serializers.ValidationError("Food item not found.")
        return value

    def create(self, validated_data):
        customer = self.context["customer"]
        food_id = validated_data["food_id"]
        favorite, _ = FavoriteFood.objects.get_or_create(
            customer=customer,
            food_id=food_id,
        )
        return favorite
