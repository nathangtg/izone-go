import httpx
from bs4 import BeautifulSoup

from scraper.httpc.client import build_client, extract_cookies, is_session_alive
from scraper.auth.session import is_valid
from scraper.endpoints.dashboard import ProfileEndpoint
from scraper.endpoints.timetable import TimetableEndpoint
from scraper.endpoints.checkin import CheckinEndpoint
from scraper.endpoints.exam_timetable import ExamTimetableEndpoint
from scraper.endpoints.exam_results import ExamResultsEndpoint
from scraper.endpoints.finance import FinanceEndpoint
from scraper.endpoints.attendance import AttendanceEndpoint
from scraper.parser.profile import ProfileResponse
from scraper.parser.timetable import TimetableResponse
from scraper.parser.icheckin import CheckinHistoryItem, CheckinResponse
from scraper.parser.exam_timetable import ExamTimetableResponse
from scraper.parser.exam_results import ExamResultsResponse
from scraper.parser.finance import FinanceResponse
from scraper.parser.attendance import AttendanceResponse
from scraper.parser.login import parse_login_error
from app.core.security import generate_token, store_session


class InvalidCredentialsError(PermissionError):
    """
    Raised when izone returns a login error message.
    Carries the parsed error text and max allowed attempts.
    """

    def __init__(self, message: str, max_attempts: int = 5):
        self.message      = message
        self.max_attempts = max_attempts
        super().__init__(message)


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

    # ── Step 1: Redirect check ────────────────────────────────────────────
    # With follow_redirects=True, if izone rejects the credentials it
    # redirects back to /login.  The final URL will contain "/login".
    # PHP session cookies (BNES_ci_session, BNES_PHPSESSID) are set on
    # every request regardless, so we cannot rely on cookie presence alone.
    if not is_session_alive(response):
        # We landed back on /login — credentials were rejected.

        # ── Step 2: Try to parse the specific error message ───────────
        # The red #msg div ("Invalid Student ID or Password …") may be
        # present in the response HTML.
        login_error = parse_login_error(response.text)
        if login_error:
            raise InvalidCredentialsError(
                message=login_error.message,
                max_attempts=login_error.max_attempts,
            )

        # No specific error found — generic rejection
        raise InvalidCredentialsError(
            message="Invalid Student ID or Password.",
            max_attempts=5,
        )

    # ── Step 3: Sanity-check cookies (fallback) ───────────────────────────
    # We were NOT redirected to /login, but verify the cookies are actually
    # present. This catches edge-cases where izone silently fails.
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


async def fetch_finance(client: httpx.AsyncClient) -> FinanceResponse:
    return await FinanceEndpoint(client).fetch()


async def fetch_exam_results(client: httpx.AsyncClient) -> ExamResultsResponse:
    return await ExamResultsEndpoint(client).fetch_all_results()


async def fetch_progress_report(client: httpx.AsyncClient, url: str) -> bytes:
    return await ExamResultsEndpoint(client).download_progress_report(url)



async def fetch_attendance(client: httpx.AsyncClient) -> AttendanceResponse:
    return await AttendanceEndpoint(client).fetch()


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


async def scrape_finance(username: str, password: str) -> FinanceResponse:
    """Login and fetch the finance data."""
    client = build_client()
    async with client:
        await _authenticate(client, username, password)
        return await FinanceEndpoint(client).fetch()


async def scrape_exam_results(username: str, password: str) -> ExamResultsResponse:
    """Login and fetch exam results for all semesters."""
    client = build_client()
    async with client:
        await _authenticate(client, username, password)
        return await ExamResultsEndpoint(client).fetch_all_results()


async def scrape_attendance(username: str, password: str) -> AttendanceResponse:
    """Login and fetch the attendance (absence records)."""
    client = build_client()
    async with client:
        await _authenticate(client, username, password)
        return await AttendanceEndpoint(client).fetch()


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
