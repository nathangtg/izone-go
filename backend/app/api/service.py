import httpx
from bs4 import BeautifulSoup

from scraper.httpc.client import build_client, extract_cookies
from scraper.auth.session import is_valid
from scraper.endpoints.dashboard import ProfileEndpoint
from scraper.endpoints.timetable import TimetableEndpoint
from scraper.endpoints.checkin import CheckinEndpoint
from scraper.parser.profile import ProfileResponse
from scraper.parser.timetable import TimetableResponse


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

async def scrape_checkin(username: str, password: str) -> ProfileResponse:
    """Login, perform a check-in, and return the updated profile."""
    client = build_client()
    async with client:
        await _authenticate(client, username, password)
        return await CheckinEndpoint(client).fetch()


async def scrape_all(username: str, password: str) -> tuple[ProfileResponse, TimetableResponse]:
    """Login once and fetch both profile and timetable."""
    client = build_client()
    async with client:
        await _authenticate(client, username, password)
        profile = await ProfileEndpoint(client).fetch()
        timetable = await TimetableEndpoint(client).fetch()
        checkin = await CheckinEndpoint(client).fetch()
        return profile, timetable
