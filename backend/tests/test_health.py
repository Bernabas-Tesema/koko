import pytest


@pytest.mark.django_db
def test_health_endpoint(api_client):
    response = api_client.get("/api/v1/health/")
    assert response.status_code == 200
    body = response.json()
    assert body.get("status") == "ok" or body.get("success") is True or "database" in body
