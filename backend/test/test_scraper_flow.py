"""
Scraper integration tests: authenticated client hitting the real iZone portal.

Run with: uv run pytest test/test_scraper_flow.py -v

Requires IZONE_USERNAME and IZONE_PASSWORD set in .env or environment.
The `auth_client` fixture is provided by conftest.py.
"""

import pytest

from scraper.httpc.client import extract_cookies, is_session_alive
from scraper.endpoints.dashboard import ProfileEndpoint
from scraper.endpoints.timetable import TimetableEndpoint
from scraper.endpoints.checkin import CheckinEndpoint
from scraper.parser.profile import ProfileResponse
from scraper.parser.timetable import TimetableResponse
from scraper.parser.icheckin import CheckinHistoryItem, CheckinResponse


# Auth

async def test_login_sets_session_cookies(auth_client):
    """Login must produce both BNES session cookies."""
    cookies = extract_cookies(auth_client)

    assert cookies.get("BNES_ci_session"), "BNES_ci_session cookie missing"
    assert cookies.get("BNES_PHPSESSID"),  "BNES_PHPSESSID cookie missing"


# Profile

async def test_profile_endpoint(auth_client):
    """ProfileEndpoint must return a fully-populated ProfileResponse."""
    profile = await ProfileEndpoint(auth_client).fetch()

    assert isinstance(profile, ProfileResponse)
    assert profile.name,           "name is empty"
    assert profile.student_id,     "student_id is empty"
    assert profile.programme,      "programme is empty"
    assert profile.programme_code, "programme_code is empty"
    assert profile.semester,       "semester is empty"


async def test_profile_parser_on_raw_html(auth_client):
    """GET /dashboard raw HTML must parse into a valid ProfileResponse."""
    response = await auth_client.get("/dashboard", headers={
        "Referer": "https://izone.sunway.edu.my/"
    })
    response.raise_for_status()

    if not is_session_alive(response):
        pytest.fail(f"Session expired — redirected to {response.url}")

    from scraper.parser.profile import parse_profile
    profile = parse_profile(response.text)

    assert isinstance(profile, ProfileResponse)
    assert profile.name,       "Parser returned empty name"
    assert profile.student_id, "Parser returned empty student_id"


# Timetable

async def test_timetable_endpoint(auth_client):
    """TimetableEndpoint must return a TimetableResponse with a list of classes."""
    timetable = await TimetableEndpoint(auth_client).fetch()

    assert isinstance(timetable, TimetableResponse)
    assert isinstance(timetable.classes, list)


async def test_timetable_parser_on_raw_html(auth_client):
    """GET /timetable raw HTML must parse into a valid TimetableResponse."""
    response = await auth_client.get("/timetable", headers={
        "Referer": "https://izone.sunway.edu.my/"
    })
    response.raise_for_status()

    if not is_session_alive(response):
        pytest.fail(f"Session expired — redirected to {response.url}")

    from scraper.parser.timetable import parse_timetable
    timetable = parse_timetable(response.text)

    assert isinstance(timetable, TimetableResponse)
    assert isinstance(timetable.classes, list)


# ── Check-in history ──────────────────────────────────────────────────────────

async def test_checkin_history_endpoint(auth_client):
    """CheckinEndpoint.fetch_history must return a list of CheckinHistoryItems."""
    history = await CheckinEndpoint(auth_client).fetch_history()

    assert isinstance(history, list)
    for item in history:
        assert isinstance(item, CheckinHistoryItem)
        assert item.subject_code,                                       "subject_code is empty"
        assert item.class_type in {"LECTURE", "PRACTICAL", "TUTORIAL", "LAB"}
        assert item.group,                                              "group is empty"
        assert item.session_time,                                       "session_time is empty"
        assert item.checkin_time,                                       "checkin_time is empty"


async def test_checkin_history_parser_on_raw_html(auth_client):
    """GET /icheckin raw HTML must parse into a list of CheckinHistoryItems."""
    response = await auth_client.get("/icheckin", headers={
        "Referer": "https://izone.sunway.edu.my/icheckin"
    })
    response.raise_for_status()

    if not is_session_alive(response):
        pytest.fail(f"Session expired — redirected to {response.url}")

    from scraper.parser.icheckin import parse_checkin_history
    history = parse_checkin_history(response.text)

    assert isinstance(history, list)


# Check-in submit

async def test_checkin_now(auth_client):
    """
    CheckinEndpoint.checkin must POST to /icheckin/iCheckinNowWithCode and
    return a CheckinResponse. Skipped when IZONE_CHECKIN_CODE is not set.
    """
    import os
    code = os.getenv("IZONE_CHECKIN_CODE")
    if not code:
        pytest.skip("IZONE_CHECKIN_CODE env var required")

    result = await CheckinEndpoint(auth_client).checkin(code)

    assert isinstance(result, CheckinResponse)
    assert result.message,                                    "checkin response message is empty"
    assert result.status in {"success", "error", "warning", "info"}


# Full-flow smoke tests

async def test_full_flow(auth_client):
    """Single session must successfully fetch profile and timetable."""
    profile   = await ProfileEndpoint(auth_client).fetch()
    timetable = await TimetableEndpoint(auth_client).fetch()

    assert profile.name,       "profile.name is empty"
    assert profile.student_id, "profile.student_id is empty"
    assert isinstance(timetable.classes, list)


async def test_full_flow_with_checkin_history(auth_client):
    """Single session must successfully fetch profile, timetable, and check-in history."""
    profile   = await ProfileEndpoint(auth_client).fetch()
    timetable = await TimetableEndpoint(auth_client).fetch()
    history   = await CheckinEndpoint(auth_client).fetch_history()

    assert profile.name,       "profile.name is empty"
    assert profile.student_id, "profile.student_id is empty"
    assert isinstance(timetable.classes, list)
    assert isinstance(history, list)


# Attendance

async def test_attendance_endpoint(auth_client):
    """AttendanceEndpoint must return an AttendanceResponse."""
    from scraper.endpoints.attendance import AttendanceEndpoint
    from scraper.parser.attendance import AttendanceResponse

    attendance = await AttendanceEndpoint(auth_client).fetch()

    assert isinstance(attendance, AttendanceResponse)
    assert isinstance(attendance.absences, list)


async def test_attendance_parser_on_raw_html(auth_client):
    """GET /attendance raw HTML must parse into a valid AttendanceResponse."""
    response = await auth_client.get("/attendance", headers={
        "Referer": "https://izone.sunway.edu.my/"
    })
    response.raise_for_status()

    if not is_session_alive(response):
        pytest.fail(f"Session expired — redirected to {response.url}")

    from scraper.parser.attendance import parse_attendance, AttendanceResponse
    attendance = parse_attendance(response.text)

    assert isinstance(attendance, AttendanceResponse)
    assert isinstance(attendance.absences, list)

