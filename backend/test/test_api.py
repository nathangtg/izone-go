"""
API integration tests: Bearer token auth flow + all protected endpoints.

Run with: uv run pytest test/test_api.py -v

Requires IZONE_USERNAME and IZONE_PASSWORD set in .env or environment.
These tests use the FastAPI ASGI test client — no running server needed.
"""

import os
import pytest
import httpx
from httpx import ASGITransport

from app.main import app
from app.core.config import settings
from app.core.redis import init_redis


# Fixtures

@pytest.fixture(scope="module", autouse=True)
async def redis():
    await init_redis()


@pytest.fixture(scope="module")
async def api_client():
    async with httpx.AsyncClient(
        transport=ASGITransport(app=app),
        base_url="http://test",
    ) as client:
        yield client


@pytest.fixture(scope="module")
async def token(api_client):
    username = settings.IZONE_USERNAME
    password = settings.IZONE_PASSWORD

    if not username or not password:
        pytest.skip("IZONE_USERNAME and IZONE_PASSWORD env vars required")

    response = await api_client.post("/auth/login", json={
        "username": username,
        "password": password,
    })

    assert response.status_code == 200, (
        f"Login failed ({response.status_code}): {response.text}"
    )

    data = response.json()
    assert "token" in data, "Response missing 'token' field"
    return data["token"]


# ── Auth ──────────────────────────────────────────────────────────────────────

async def test_login_returns_bearer_token(api_client):
    """POST /auth/login with valid credentials returns an izg_ Bearer token."""
    username = settings.IZONE_USERNAME
    password = settings.IZONE_PASSWORD

    if not username or not password:
        pytest.skip("IZONE_USERNAME and IZONE_PASSWORD env vars required")

    response = await api_client.post("/auth/login", json={
        "username": username,
        "password": password,
    })

    assert response.status_code == 200
    data = response.json()
    assert data.get("token", "").startswith("izg_"), "Token should start with 'izg_'"
    assert data.get("token_type") == "bearer"


async def test_protected_route_without_token_returns_401(api_client):
    """Accessing a protected route without an Authorization header returns 401."""
    response = await api_client.get("/profile")

    assert response.status_code in (401, 403)


async def test_protected_route_with_bogus_token_returns_401(api_client):
    """Accessing a protected route with a made-up token returns 401."""
    response = await api_client.get("/profile", headers={
        "Authorization": "Bearer izg_thisisnotavalidtoken"
    })

    assert response.status_code == 401


# Protected endpoints

async def test_get_profile(api_client, token):
    """GET /profile returns a valid ProfileResponse."""
    response = await api_client.get("/profile", headers={
        "Authorization": f"Bearer {token}"
    })

    assert response.status_code == 200
    data = response.json()
    assert data.get("name"),           "name is empty"
    assert data.get("student_id"),     "student_id is empty"
    assert data.get("programme"),      "programme is empty"
    assert data.get("programme_code"), "programme_code is empty"
    assert data.get("semester"),       "semester is empty"


async def test_get_timetable(api_client, token):
    """GET /timetable returns a TimetableResponse with a classes list."""
    response = await api_client.get("/timetable", headers={
        "Authorization": f"Bearer {token}"
    })

    assert response.status_code == 200
    assert isinstance(response.json().get("classes"), list)


async def test_get_checkin_history(api_client, token):
    """GET /checkin returns a list of CheckinHistoryItems."""
    response = await api_client.get("/checkin", headers={
        "Authorization": f"Bearer {token}"
    })

    assert response.status_code == 200
    data = response.json()
    assert isinstance(data, list)

    for item in data:
        assert item.get("subject_code"), "subject_code empty"
        assert item.get("class_type") in {"LECTURE", "PRACTICAL", "TUTORIAL", "LAB"}
        assert item.get("session_time"), "session_time empty"
        assert item.get("checkin_time"), "checkin_time empty"


async def test_post_checkin_now(api_client, token):
    """
    POST /checkin/now with a valid code returns a CheckinResponse.
    Skipped when IZONE_CHECKIN_CODE is not set.
    """
    code = os.getenv("IZONE_CHECKIN_CODE")
    if not code:
        pytest.skip("IZONE_CHECKIN_CODE env var required")

    response = await api_client.post("/checkin/now",
        headers={"Authorization": f"Bearer {token}"},
        json={"checkin_code": code},
    )

    assert response.status_code == 200
    data = response.json()
    assert data.get("message"), "response message is empty"
    assert data.get("status") in {"success", "error", "warning", "info"}


async def test_get_all(api_client, token):
    """GET /all returns profile, timetable, and check-in history in one response."""
    response = await api_client.get("/all", headers={
        "Authorization": f"Bearer {token}"
    })

    assert response.status_code == 200
    data = response.json()

    profile = data.get("profile", {})
    assert profile.get("name"),       "profile.name empty"
    assert profile.get("student_id"), "profile.student_id empty"

    assert isinstance(data.get("timetable", {}).get("classes"), list)
    assert isinstance(data.get("checkin"), list)


async def test_get_attendance(api_client, token):
    """GET /attendance returns an AttendanceResponse with an absences list."""
    response = await api_client.get("/attendance", headers={
        "Authorization": f"Bearer {token}"
    })

    assert response.status_code == 200
    assert isinstance(response.json().get("absences"), list)



# Public endpoints
async def test_health_check(api_client):
    """GET / returns {"status": "ok"} without authentication."""
    response = await api_client.get("/")

    assert response.status_code == 200
    assert response.json().get("status") == "ok"
