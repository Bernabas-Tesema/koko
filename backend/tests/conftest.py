import pytest
from rest_framework.test import APIClient

from apps.users.models import Role


@pytest.fixture
def api_client():
    return APIClient()


@pytest.fixture
def roles(db):
    mapping = {
        Role.Code.CUSTOMER: "Customer",
        Role.Code.BUSINESS_OWNER: "Business Owner",
        Role.Code.DELIVERY_DRIVER: "Delivery Driver",
        Role.Code.SUPER_ADMIN: "Super Admin",
    }
    created = {}
    for code, name in mapping.items():
        created[code], _ = Role.objects.get_or_create(code=code, defaults={"name": name})
    return created
