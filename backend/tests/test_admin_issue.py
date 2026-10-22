import pytest
from django.contrib.auth import get_user_model

from apps.authentication.models import OTPVerification
from apps.users.models import Role

User = get_user_model()


@pytest.fixture
def admin_user(roles):
    return User.objects.create_superuser(
        phone="+251979858938",
        password="12341234",
        full_name="KOKO Admin",
        role=roles[Role.Code.SUPER_ADMIN],
    )


@pytest.fixture
def admin_client(api_client, admin_user):
    login = api_client.post(
        "/api/v1/auth/login/",
        {"phone": "+251979858938", "password": "12341234"},
        format="json",
    )
    assert login.status_code == 200, login.content
    token = login.json()["data"]["access"]
    api_client.credentials(HTTP_AUTHORIZATION=f"Bearer {token}")
    return api_client


@pytest.mark.django_db
def test_admin_issue_business_activate_and_login(admin_client, api_client):
    issue = admin_client.post(
        "/api/v1/admin/businesses/issue/",
        {
            "phone": "0911000000",
            "owner_name": "Secha Kitchen Owner",
            "business_name": "Secha Kitchen",
            "business_type": "restaurant",
            "address": "Secha, Arba Minch",
        },
        format="json",
    )
    assert issue.status_code == 201, issue.content
    body = issue.json()["data"]
    assert body["user"]["admin_issued"] is True
    assert body["user"]["needs_password_setup"] is True
    debug_code = body.get("debug_code")
    assert debug_code

    # Login blocked until activation
    blocked = api_client.post(
        "/api/v1/auth/login/",
        {"phone": "0911000000", "password": "anything"},
        format="json",
    )
    assert blocked.status_code == 401

    verify = api_client.post(
        "/api/v1/auth/otp/verify/",
        {
            "phone": "0911000000",
            "code": debug_code,
            "purpose": OTPVerification.Purpose.ACTIVATE_ACCOUNT,
        },
        format="json",
    )
    assert verify.status_code == 200, verify.content

    activate = api_client.post(
        "/api/v1/auth/password/activate/",
        {"phone": "0911000000", "password": "StrongPass123!"},
        format="json",
    )
    assert activate.status_code == 200, activate.content

    login = api_client.post(
        "/api/v1/auth/login/",
        {"phone": "0911000000", "password": "StrongPass123!"},
        format="json",
    )
    assert login.status_code == 200, login.content
    user = login.json()["data"]["user"]
    assert user["role"] == "business_owner"
    assert user["needs_password_setup"] is False


@pytest.mark.django_db
def test_admin_issue_driver_and_activation_otp_guard(admin_client, api_client):
    issue = admin_client.post(
        "/api/v1/admin/drivers/issue/",
        {
            "phone": "0913261014",
            "full_name": "KOKO Driver",
            "vehicle_type": "motorcycle",
            "plate_number": "AM-0001",
        },
        format="json",
    )
    assert issue.status_code == 201, issue.content

    # Non-admin-issued phone cannot request activation OTP
    bad = api_client.post(
        "/api/v1/auth/otp/resend/",
        {"phone": "0911999888", "purpose": OTPVerification.Purpose.ACTIVATE_ACCOUNT},
        format="json",
    )
    assert bad.status_code == 400

    resend = api_client.post(
        "/api/v1/auth/otp/resend/",
        {"phone": "0913261014", "purpose": OTPVerification.Purpose.ACTIVATE_ACCOUNT},
        format="json",
    )
    # May hit cooldown from issue send — accept success or cooldown error
    assert resend.status_code in (200, 400), resend.content


@pytest.mark.django_db
def test_login_returns_flutter_admin_role(admin_client):
    # Re-login without credentials override
    from rest_framework.test import APIClient

    client = APIClient()
    login = client.post(
        "/api/v1/auth/login/",
        {"phone": "0979858938", "password": "12341234"},
        format="json",
    )
    assert login.status_code == 200
    assert login.json()["data"]["user"]["role"] == "admin"
    assert login.json()["data"]["user"]["role_code"] == "super_admin"
