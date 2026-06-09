"""
Integration test: Login → Profile → Timetable
Run with: uv run pytest test/test_scraper_flow.py -v -s
"""

import pytest

from scraper.httpc.client import extract_cookies, is_session_alive
from scraper.endpoints.dashboard import ProfileEndpoint
from scraper.endpoints.timetable import TimetableEndpoint
from scraper.parser.profile import parse_profile, ProfileResponse
from scraper.parser.timetable import parse_timetable, TimetableResponse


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