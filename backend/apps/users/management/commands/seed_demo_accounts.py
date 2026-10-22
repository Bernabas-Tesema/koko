"""
Seed demo accounts aligned with Flutter mock credentials.

  python manage.py seed_roles
  python manage.py seed_demo_accounts

Admin:     +251979858938 / 12341234
Customer:  +251911223344 / 12345678
Restaurant:+251911000000  (admin-issued — activate via OTP, then set password)
Driver:    +251913261014  (admin-issued — activate via OTP, then set password)
"""

from django.core.management.base import BaseCommand

from apps.authentication.services import AuthService
from apps.common.phone import normalize_ethiopian_phone
from apps.users.models import Role, User


class Command(BaseCommand):
    help = "Seed demo admin, customer, restaurant, and driver accounts for local testing"

    def handle(self, *args, **options):
        Role.objects.get_or_create(code=Role.Code.SUPER_ADMIN, defaults={"name": "Super Admin"})
        Role.objects.get_or_create(code=Role.Code.CUSTOMER, defaults={"name": "Customer"})
        Role.objects.get_or_create(code=Role.Code.BUSINESS_OWNER, defaults={"name": "Business Owner"})
        Role.objects.get_or_create(code=Role.Code.DELIVERY_DRIVER, defaults={"name": "Delivery Driver"})

        admin_phone = normalize_ethiopian_phone("0979858938")
        if not User.objects.filter(phone=admin_phone).exists():
            User.objects.create_superuser(
                phone=admin_phone,
                password="12341234",
                full_name="KOKO Admin",
            )
            self.stdout.write(self.style.SUCCESS(f"Admin created: {admin_phone} / 12341234"))
        else:
            self.stdout.write(f"Admin already exists: {admin_phone}")

        customer_phone = normalize_ethiopian_phone("0911223344")
        if not User.objects.filter(phone=customer_phone).exists():
            user = AuthService.register_customer(
                full_name="KOKO Customer",
                phone=customer_phone,
                password="12345678",
            )
            user.phone_verified = True
            user.save(update_fields=["phone_verified", "updated_at"])
            self.stdout.write(self.style.SUCCESS(f"Customer created: {customer_phone} / 12345678"))
        else:
            self.stdout.write(f"Customer already exists: {customer_phone}")

        biz_phone = normalize_ethiopian_phone("0911000000")
        if not User.objects.filter(phone=biz_phone).exists():
            user, profile, otp = AuthService.issue_business_account(
                data={
                    "phone": biz_phone,
                    "owner_name": "Secha Kitchen Owner",
                    "business_name": "Secha Kitchen",
                    "business_type": "restaurant",
                    "address": "Secha, Arba Minch",
                    "city": "Arba Minch",
                },
                send_otp=True,
            )
            code = otp.code if otp else "?"
            self.stdout.write(
                self.style.SUCCESS(
                    f"Restaurant issued: {biz_phone} (activate OTP debug={code})"
                )
            )
        else:
            self.stdout.write(f"Restaurant already exists: {biz_phone}")

        driver_phone = normalize_ethiopian_phone("0913261014")
        if not User.objects.filter(phone=driver_phone).exists():
            user, profile, otp = AuthService.issue_driver_account(
                data={
                    "phone": driver_phone,
                    "full_name": "KOKO Driver",
                    "vehicle_type": "motorcycle",
                    "plate_number": "AM-0001",
                },
                send_otp=True,
            )
            code = otp.code if otp else "?"
            self.stdout.write(
                self.style.SUCCESS(f"Driver issued: {driver_phone} (activate OTP debug={code})")
            )
        else:
            self.stdout.write(f"Driver already exists: {driver_phone}")

        self.stdout.write(self.style.SUCCESS("Demo accounts ready."))
