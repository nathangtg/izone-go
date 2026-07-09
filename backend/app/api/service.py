import httpx
from bs4 import BeautifulSoup

from scraper.httpc.client import build_client, extract_cookies
from scraper.auth.session import is_valid
from scraper.endpoints.dashboard import ProfileEndpoint
from scraper.endpoints.timetable import TimetableEndpoint
from scraper.endpoints.checkin import CheckinEndpoint
from scraper.endpoints.exam_timetable import ExamTimetableEndpoint
from scraper.parser.profile import ProfileResponse
from scraper.parser.timetable import TimetableResponse
from scraper.parser.icheckin import CheckinHistoryItem, CheckinResponse
from scraper.parser.exam_timetable import ExamTimetableResponse
from app.core.security import generate_token, store_session


async def _authenticate(client: httpx.AsyncClient, username: str, password: str) -> None:
    """Perform the full iZone login sequence on the given client."""
    login_page = await client.get("/login")
    soup = BeautifulSoup(login_page.text, "lxml")
    token_el = soup.select_one('input[name="__ncforminfo"]')
    token = token_el["value"] if token_el else ""

    response = await client.post("/login", data={
        "form_action":          "submitted",
        "student_uid":          username,
        "password":             password,
        "g-recaptcha-response": "",
        "__ncforminfo":         token,
    })
    response.raise_for_status()

    cookies = extract_cookies(client)
    if not is_valid(cookies):
        raise PermissionError("Login failed — invalid session cookies")


async def verify_login(username: str, password: str) -> bool:
    """Return True if credentials produce a valid session."""
    client = build_client()
    async with client:
        try:
            await _authenticate(client, username, password)
            return True
        except (PermissionError, httpx.HTTPStatusError):
            return False


async def create_session(username: str, password: str) -> str:
    """
    Login, persist cookies in Redis, and return a Bearer token.
    The token can be used to authenticate all subsequent requests.
    """
    client = build_client()
    async with client:
        await _authenticate(client, username, password)
        cookies = extract_cookies(client)

    token = generate_token()
    await store_session(token, cookies)
    return token


# ── Authenticated-client variants (used by token-secured routes) ──────────────

async def fetch_profile(client: httpx.AsyncClient) -> ProfileResponse:
    return await ProfileEndpoint(client).fetch()


async def fetch_timetable(client: httpx.AsyncClient) -> TimetableResponse:
    return await TimetableEndpoint(client).fetch()


async def fetch_checkin_history(client: httpx.AsyncClient) -> list[CheckinHistoryItem]:
    return await CheckinEndpoint(client).fetch_history()


async def fetch_exam_timetable(client: httpx.AsyncClient) -> ExamTimetableResponse:
    return await ExamTimetableEndpoint(client).fetch()


async def fetch_checkin_now(
    client: httpx.AsyncClient, checkin_code: str
) -> CheckinResponse:
    return await CheckinEndpoint(client).checkin(checkin_code)


async def fetch_all(
    client: httpx.AsyncClient,
) -> tuple[ProfileResponse, TimetableResponse, ExamTimetableResponse, list[CheckinHistoryItem]]:
    profile       = await ProfileEndpoint(client).fetch()
    timetable     = await TimetableEndpoint(client).fetch()
    exam_timetable = await ExamTimetableEndpoint(client).fetch()
    history       = await CheckinEndpoint(client).fetch_history()
    return profile, timetable, exam_timetable, history


async def scrape_profile(username: str, password: str) -> ProfileResponse:
    """Login and fetch the student profile."""
    client = build_client()
    async with client:
        await _authenticate(client, username, password)
        return await ProfileEndpoint(client).fetch()


async def scrape_timetable(username: str, password: str) -> TimetableResponse:
    """Login and fetch the timetable."""
    client = build_client()
    async with client:
        await _authenticate(client, username, password)
        return await TimetableEndpoint(client).fetch()

async def scrape_exam_timetable(username: str, password: str) -> ExamTimetableResponse:
    """Login and fetch the exam timetable."""
    client = build_client()
    async with client:
        await _authenticate(client, username, password)
        return await ExamTimetableEndpoint(client).fetch()


async def scrape_all(username: str, password: str) -> tuple[ProfileResponse, TimetableResponse, ExamTimetableResponse, list[CheckinHistoryItem]]:
    """Login once and fetch profile, timetable, exam timetable, and check-in history."""
    client = build_client()
    async with client:
        await _authenticate(client, username, password)
        profile        = await ProfileEndpoint(client).fetch()
        timetable      = await TimetableEndpoint(client).fetch()
        exam_timetable = await ExamTimetableEndpoint(client).fetch()
        history        = await CheckinEndpoint(client).fetch_history()
        return profile, timetable, exam_timetable, history
