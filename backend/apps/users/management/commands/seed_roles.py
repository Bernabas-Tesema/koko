from django.core.management.base import BaseCommand

from apps.users.models import Role


class Command(BaseCommand):
    help = "Seed default RBAC roles for KOKO Delivery"

    def handle(self, *args, **options):
        roles = [
            (Role.Code.SUPER_ADMIN, "Super Admin"),
            (Role.Code.BUSINESS_OWNER, "Business Owner"),
            (Role.Code.DELIVERY_DRIVER, "Delivery Driver"),
            (Role.Code.CUSTOMER, "Customer"),
        ]
        for code, name in roles:
            obj, created = Role.objects.get_or_create(code=code, defaults={"name": name})
            action = "Created" if created else "Exists"
            self.stdout.write(f"{action}: {obj.code}")
