"""API tests for the URL shortener contract."""

from __future__ import annotations

from fastapi.testclient import TestClient


def test_health_returns_ok(client: TestClient) -> None:
    response = client.get("/health")

    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "ok"
    assert body["version"]


def test_ready_checks_database(client: TestClient) -> None:
    response = client.get("/ready")

    assert response.status_code == 200
    assert response.json()["status"] == "ready"


def test_metrics_exposes_request_counters(client: TestClient) -> None:
    client.get("/health")

    response = client.get("/metrics")

    assert response.status_code == 200
    assert "http_requests_total" in response.text
    assert 'path="/health"' in response.text
    assert 'status="200"' in response.text


def test_create_short_link_and_follow_it(client: TestClient) -> None:
    target = "https://example.com/very/long/path?q=1"

    created = client.post("/urls", json={"url": target})

    assert created.status_code == 201
    body = created.json()
    assert body["target_url"] == target
    assert body["short_url"] == f"http://testserver/{body['code']}"

    followed = client.get(f"/{body['code']}", follow_redirects=False)

    assert followed.status_code == 307
    assert followed.headers["location"] == target


def test_create_rejects_invalid_url(client: TestClient) -> None:
    response = client.post("/urls", json={"url": "not-a-url"})

    assert response.status_code == 422


def test_unknown_code_returns_404(client: TestClient) -> None:
    response = client.get("/does-not-exist", follow_redirects=False)

    assert response.status_code == 404
    assert response.json() == {"detail": "Short link not found"}
