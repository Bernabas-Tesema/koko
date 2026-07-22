import pytest


@pytest.mark.django_db
def test_customer_register_and_login(api_client, roles):
    register = api_client.post(
        "/api/v1/auth/register/",
        {
            "full_name": "Test User",
            "phone": "+251911000001",
            "password": "StrongPass123!",
            "email": "test@example.com",
        },
        format="json",
    )
    assert register.status_code in (200, 201), register.content
    login = api_client.post(
        "/api/v1/auth/login/",
        {"phone": "+251911000001", "password": "StrongPass123!"},
        format="json",
    )
    assert login.status_code == 200, login.content
    data = login.json().get("data", login.json())
    assert "access" in data
