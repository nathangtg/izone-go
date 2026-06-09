"""
API integration tests: Bearer token auth flow + all protected endpoints.

Run with: uv run pytest test/test_api.py -v -s

These tests hit the real iZone portal. They require:
  IZONE_USERNAME and IZONE_PASSWORD set in .env or environment.

The test suite exercises two distinct layers:
  1. The auth flow  — POST /auth/login issues a token, bad creds return 401.
  2. The API routes — all protected endpoints work with a valid token and
                      return 401 when the token is missing or bogus.
"""

import pytest
import httpx
from httpx import ASGITransport

from app.main import app
from app.core.config import settings
from app.core.redis import init_redis


#  Fixtures

@pytest.fixture(scope="module", autouse=True)
async def redis():
    """Initialise Redis once for the whole module."""
    await init_redis()


@pytest.fixture(scope="module")
async def api_client():
    """
    Module-scoped ASGI test client — wraps the FastAPI app directly.
    No running server required.
    """
    async with httpx.AsyncClient(
        transport=ASGITransport(app=app),
        base_url="http://test",
    ) as client:
        yield client


@pytest.fixture(scope="module")
async def token(api_client):
    """
    Login once per module and return the Bearer token.
    Skips the whole module if credentials are not configured.
    """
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


# Auth tests

@pytest.mark.asyncio
async def test_login_returns_token(api_client):
    """POST /auth/login with valid credentials returns a Bearer token."""
    username = settings.IZONE_USERNAME
    password = settings.IZONE_PASSWORD

    if not username or not password:
        pytest.skip("IZONE_USERNAME and IZONE_PASSWORD env vars required")

    response = await api_client.post("/auth/login", json={
        "username": username,
        "password": password,
    })

    print(f"\n{'='*60}")
    print(f" POST /auth/login")
    print(f"{'='*60}")
    print(f"  Status: {response.status_code}")

    data = response.json()
    token = data.get("token", "")
    print(f"  Token:  {token[:30]}...")
    print(f"  Type:   {data.get('token_type')}")

    assert response.status_code == 200
    assert token.startswith("izg_"), "Token should start with 'izg_'"
    assert data.get("token_type") == "bearer"


@pytest.mark.asyncio
async def test_protected_route_without_token(api_client):
    """Accessing a protected route without Authorization header returns 401/403."""
    response = await api_client.get("/profile")

    print(f"\n{'='*60}")
    print(f" GET /profile (no token)")
    print(f"{'='*60}")
    print(f"  Status: {response.status_code}")

    assert response.status_code in (401, 403)


@pytest.mark.asyncio
async def test_protected_route_with_bogus_token(api_client):
    """Accessing a protected route with a made-up token returns 401."""
    response = await api_client.get("/profile", headers={
        "Authorization": "Bearer izg_thisisnotavalidtoken"
    })

    print(f"\n{'='*60}")
    print(f" GET /profile (bogus token)")
    print(f"{'='*60}")
    print(f"  Status:  {response.status_code}")
    print(f"  Detail:  {response.json().get('detail')}")

    assert response.status_code == 401


# Protected endpoint tests ──────────────────────────────────────────────────

@pytest.mark.asyncio
async def test_get_profile(api_client, token):
    """GET /profile returns a valid ProfileResponse."""
    response = await api_client.get("/profile", headers={
        "Authorization": f"Bearer {token}"
    })

    print(f"\n{'='*60}")
    print(f" GET /profile")
    print(f"{'='*60}")
    print(f"  Status: {response.status_code}")

    assert response.status_code == 200

    data = response.json()
    print(f"  Name:       {data.get('name')}")
    print(f"  Student ID: {data.get('student_id')}")
    print(f"  Programme:  {data.get('programme')} ({data.get('programme_code')})")
    print(f"  Semester:   {data.get('semester')} | {data.get('semester_period')}")

    assert data.get("name"),           "name is empty"
    assert data.get("student_id"),     "student_id is empty"
    assert data.get("programme"),      "programme is empty"
    assert data.get("programme_code"), "programme_code is empty"
    assert data.get("semester"),       "semester is empty"


@pytest.mark.asyncio
async def test_get_timetable(api_client, token):
    """GET /timetable returns a valid TimetableResponse."""
    response = await api_client.get("/timetable", headers={
        "Authorization": f"Bearer {token}"
    })

    print(f"\n{'='*60}")
    print(f" GET /timetable")
    print(f"{'='*60}")
    print(f"  Status:        {response.status_code}")

    assert response.status_code == 200

    data = response.json()
    classes = data.get("classes", [])
    print(f"  Total classes: {len(classes)}")
    for entry in classes:
        print(f"  {entry.get('day')} {entry.get('date')} | {entry.get('time')}")
        print(f"    {entry.get('code')} - {entry.get('subject')}")

    assert isinstance(classes, list)


@pytest.mark.asyncio
async def test_get_checkin_history(api_client, token):
    """GET /checkin returns a list of CheckinHistoryItem."""
    response = await api_client.get("/checkin", headers={
        "Authorization": f"Bearer {token}"
    })

    print(f"\n{'='*60}")
    print(f" GET /checkin")
    print(f"{'='*60}")
    print(f"  Status:        {response.status_code}")

    assert response.status_code == 200

    data = response.json()
    assert isinstance(data, list)
    print(f"  Total records: {len(data)}")

    for item in data:
        print(f"  {item.get('subject_code')} | {item.get('class_type')} | Group {item.get('group')}")
        print(f"    Session: {item.get('session_time')}  Checked in: {item.get('checkin_time')}")
        assert item.get("subject_code"), "subject_code empty"
        assert item.get("class_type") in {"LECTURE", "PRACTICAL", "TUTORIAL", "LAB"}
        assert item.get("session_time"), "session_time empty"
        assert item.get("checkin_time"), "checkin_time empty"


@pytest.mark.asyncio
async def test_post_checkin_now(api_client, token):
    """
    POST /checkin/now with a code returns a CheckinResponse.
    Requires IZONE_CHECKIN_CODE env var; skipped otherwise.
    """
    import os
    code = os.getenv("IZONE_CHECKIN_CODE")
    if not code:
        pytest.skip("IZONE_CHECKIN_CODE env var required")

    response = await api_client.post("/checkin/now",
        headers={"Authorization": f"Bearer {token}"},
        json={"checkin_code": code},
    )

    print(f"\n{'='*60}")
    print(f" POST /checkin/now")
    print(f"{'='*60}")
    print(f"  Status:  {response.status_code}")

    assert response.status_code == 200

    data = response.json()
    print(f"  Message: {data.get('message')}")

    notification = data.get("notification")
    if notification:
        print(f"  Notification status:  {notification.get('status')}")
        print(f"  Notification message: {notification.get('message')}")

    assert data.get("message"), "response message is empty"


@pytest.mark.asyncio
async def test_get_all(api_client, token):
    """GET /all returns profile + timetable + checkin history in one call."""
    response = await api_client.get("/all", headers={
        "Authorization": f"Bearer {token}"
    })

    print(f"\n{'='*60}")
    print(f" GET /all")
    print(f"{'='*60}")
    print(f"  Status: {response.status_code}")

    assert response.status_code == 200

    data = response.json()
    profile   = data.get("profile", {})
    timetable = data.get("timetable", {})
    checkin   = data.get("checkin", [])

    print(f"  Student:          {profile.get('name')} ({profile.get('student_id')})")
    print(f"  Classes this week: {len(timetable.get('classes', []))}")
    print(f"  Check-in records: {len(checkin)}")

    assert profile.get("name"),       "profile.name empty"
    assert profile.get("student_id"), "profile.student_id empty"
    assert isinstance(timetable.get("classes"), list)
    assert isinstance(checkin, list)


@pytest.mark.asyncio
async def test_health_check(api_client):
    """GET / returns service status without authentication."""
    response = await api_client.get("/")

    print(f"\n{'='*60}")
    print(f" GET /")
    print(f"{'='*60}")
    print(f"  Status: {response.status_code}")
    print(f"  Body:   {response.json()}")

    assert response.status_code == 200
    assert response.json().get("status") == "ok"
