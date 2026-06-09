"""
Integration test: Login → Profile → Timetable → Checkin
Run with: uv run pytest test/test_scraper_flow.py -v -s
"""

import pytest

from scraper.httpc.client import extract_cookies, is_session_alive
from scraper.endpoints.dashboard import ProfileEndpoint
from scraper.endpoints.timetable import TimetableEndpoint
from scraper.endpoints.checkin import CheckinEndpoint
from scraper.parser.profile import parse_profile, ProfileResponse
from scraper.parser.timetable import parse_timetable, TimetableResponse
from scraper.parser.icheckin import (
    parse_checkin_history,
    parse_checkin_response,
    CheckinHistoryItem,
    CheckinResponse,
)


# Tests

@pytest.mark.asyncio
async def test_login(auth_client):
    """Verify login produced valid session cookies."""
    cookies = extract_cookies(auth_client)

    print(f"\n{'='*60}")
    print(f" LOGIN")
    print(f"{'='*60}")
    print(f"  BNES_ci_session: {cookies['BNES_ci_session'][:30]}...")
    print(f"  BNES_PHPSESSID:  {cookies['BNES_PHPSESSID'][:30]}...")

    assert cookies.get("BNES_ci_session"), "Missing BNES_ci_session"
    assert cookies.get("BNES_PHPSESSID"),  "Missing BNES_PHPSESSID"


@pytest.mark.asyncio
async def test_profile_endpoint(auth_client):
    """Fetch and parse profile via ProfileEndpoint."""
    profile = await ProfileEndpoint(auth_client).fetch()

    print(f"\n{'='*60}")
    print(f" PROFILE ENDPOINT")
    print(f"{'='*60}")
    print(f"  Name:            {profile.name}")
    print(f"  Student ID:      {profile.student_id}")
    print(f"  Programme:       {profile.programme} ({profile.programme_code})")
    print(f"  Intake:          {profile.intake}")
    print(f"  Study Mode:      {profile.study_mode}")
    print(f"  Semester:        {profile.semester}")
    print(f"  Semester Period: {profile.semester_period}")

    assert profile.name,           "name is empty"
    assert profile.student_id,     "student_id is empty"
    assert profile.programme,      "programme is empty"
    assert profile.programme_code, "programme_code is empty"
    assert profile.semester,       "semester is empty"


@pytest.mark.asyncio
async def test_timetable_endpoint(auth_client):
    """Fetch and parse timetable via TimetableEndpoint."""
    timetable = await TimetableEndpoint(auth_client).fetch()

    print(f"\n{'='*60}")
    print(f" TIMETABLE ENDPOINT")
    print(f"{'='*60}")
    print(f"  Total classes: {len(timetable.classes)}")
    for entry in timetable.classes:
        print(f"  {entry.day} {entry.date} | {entry.time}")
        print(f"    {entry.code} - {entry.subject}")
        print(f"    Venue: {entry.venue} | Lecturer: {entry.lecturer}")

    assert isinstance(timetable.classes, list)


@pytest.mark.asyncio
async def test_profile_parser_raw(auth_client):
    """Hit /dashboard directly and run parse_profile() on raw HTML."""
    response = await auth_client.get("/dashboard", headers={
        "Referer": "https://izone.sunway.edu.my/"
    })

    print(f"\n{'='*60}")
    print(f" PROFILE PARSER (RAW)")
    print(f"{'='*60}")
    print(f"  Final URL:         {response.url}")
    print(f"  Status:            {response.status_code}")
    print(f"  Session alive:     {is_session_alive(response)}")
    print(f"  Has panel:         {'panel-dashboard-profile' in response.text}")

    if not is_session_alive(response):
        pytest.fail(f"Redirected to login — url: {response.url}")

    profile = parse_profile(response.text)

    print(f"  name:            '{profile.name}'")
    print(f"  student_id:      '{profile.student_id}'")
    print(f"  programme:       '{profile.programme}'")
    print(f"  programme_code:  '{profile.programme_code}'")
    print(f"  semester:        '{profile.semester}'")
    print(f"  semester_period: '{profile.semester_period}'")

    assert isinstance(profile, ProfileResponse)
    assert profile.name,       "Parser returned empty name"
    assert profile.student_id, "Parser returned empty student_id"


@pytest.mark.asyncio
async def test_timetable_parser_raw(auth_client):
    """Hit /timetable directly and run parse_timetable() on raw HTML."""
    response = await auth_client.get("/timetable", headers={
        "Referer": "https://izone.sunway.edu.my/"
    })

    print(f"\n{'='*60}")
    print(f" TIMETABLE PARSER (RAW)")
    print(f"{'='*60}")
    print(f"  Final URL:     {response.url}")
    print(f"  Session alive: {is_session_alive(response)}")
    print(f"  HTML length:   {len(response.text)} chars")

    if not is_session_alive(response):
        pytest.fail(f"Redirected to login — url: {response.url}")

    timetable = parse_timetable(response.text)

    print(f"  Total classes: {len(timetable.classes)}")
    for i, entry in enumerate(timetable.classes):
        print(f"\n  Class {i + 1}:")
        print(f"    day:      '{entry.day}'")
        print(f"    date:     '{entry.date}'")
        print(f"    time:     '{entry.time}'")
        print(f"    code:     '{entry.code}'")
        print(f"    subject:  '{entry.subject}'")
        print(f"    venue:    '{entry.venue}'")
        print(f"    lecturer: '{entry.lecturer}'")

    assert isinstance(timetable, TimetableResponse)
    assert isinstance(timetable.classes, list)


@pytest.mark.asyncio
async def test_full_flow(auth_client):
    """End-to-end: profile + timetable from the same authenticated session."""
    profile   = await ProfileEndpoint(auth_client).fetch()
    timetable = await TimetableEndpoint(auth_client).fetch()

    print(f"\n{'='*60}")
    print(f" FULL FLOW SUMMARY")
    print(f"{'='*60}")
    print(f"  Student:           {profile.name} ({profile.student_id})")
    print(f"  Programme:         {profile.programme} ({profile.programme_code})")
    print(f"  Semester:          {profile.semester} | {profile.semester_period}")
    print(f"  Classes this week: {len(timetable.classes)}")

    if timetable.classes:
        c = timetable.classes[0]
        print(f"  Next class:        {c.code} - {c.subject}")
        print(f"                     {c.day} {c.date} @ {c.time}")
        print(f"                     {c.venue} | {c.lecturer}")

    assert profile.name,       "profile name empty"
    assert profile.student_id, "student_id empty"
    assert isinstance(timetable.classes, list)


# ── Check-in tests ────────────────────────────────────────────────────────────

@pytest.mark.asyncio
async def test_checkin_history_endpoint(auth_client):
    """Fetch and parse check-in history via CheckinEndpoint."""
    history = await CheckinEndpoint(auth_client).fetch_history()

    print(f"\n{'='*60}")
    print(f" CHECKIN HISTORY ENDPOINT")
    print(f"{'='*60}")
    print(f"  Total records: {len(history)}")
    for item in history:
        print(f"  {item.subject_code} | {item.class_type} | Group {item.group}")
        print(f"    Session: {item.session_time}  Checked in: {item.checkin_time}")

    assert isinstance(history, list)
    for item in history:
        assert isinstance(item, CheckinHistoryItem)
        assert item.subject_code, "subject_code is empty"
        assert item.class_type in {"LECTURE", "PRACTICAL", "TUTORIAL", "LAB"}
        assert item.group,        "group is empty"
        assert item.session_time, "session_time is empty"
        assert item.checkin_time, "checkin_time is empty"


@pytest.mark.asyncio
async def test_checkin_history_parser_raw(auth_client):
    """Hit /icheckin directly and run parse_checkin_history() on raw HTML."""
    response = await auth_client.get("/icheckin", headers={
        "Referer": "https://izone.sunway.edu.my"
    })

    print(f"\n{'='*60}")
    print(f" CHECKIN HISTORY PARSER (RAW)")
    print(f"{'='*60}")
    print(f"  Final URL:     {response.url}")
    print(f"  Status:        {response.status_code}")
    print(f"  Session alive: {is_session_alive(response)}")

    if not is_session_alive(response):
        pytest.fail(f"Redirected to login — url: {response.url}")

    history = parse_checkin_history(response.text)

    print(f"  Total records: {len(history)}")
    for i, item in enumerate(history):
        print(f"\n  Record {i + 1}:")
        print(f"    subject_code: '{item.subject_code}'")
        print(f"    class_type:   '{item.class_type}'")
        print(f"    group:        '{item.group}'")
        print(f"    session_time: '{item.session_time}'")
        print(f"    checkin_time: '{item.checkin_time}'")

    assert isinstance(history, list)


@pytest.mark.asyncio
async def test_full_flow_with_checkin(auth_client):
    """End-to-end: profile + timetable + check-in history from the same session."""
    profile   = await ProfileEndpoint(auth_client).fetch()
    timetable = await TimetableEndpoint(auth_client).fetch()
    history   = await CheckinEndpoint(auth_client).fetch_history()

    print(f"\n{'='*60}")
    print(f" FULL FLOW SUMMARY (WITH CHECKIN)")
    print(f"{'='*60}")
    print(f"  Student:            {profile.name} ({profile.student_id})")
    print(f"  Programme:          {profile.programme} ({profile.programme_code})")
    print(f"  Semester:           {profile.semester} | {profile.semester_period}")
    print(f"  Classes this week:  {len(timetable.classes)}")
    print(f"  Check-in records:   {len(history)}")

    if history:
        h = history[0]
        print(f"  Last check-in:      {h.subject_code} {h.class_type} Group {h.group}")
        print(f"                      Session {h.session_time} → in at {h.checkin_time}")

    assert profile.name,       "profile name empty"
    assert profile.student_id, "student_id empty"
    assert isinstance(timetable.classes, list)
    assert isinstance(history, list)