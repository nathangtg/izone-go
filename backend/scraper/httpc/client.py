import httpx
from scraper.httpc.headers import BASE_HEADERS
from app.core.config import settings


def build_client(cookies: dict | None = None) -> httpx.AsyncClient:
    """
    Factory that creates a fresh httpx client preloaded with
    base headers and optionally injected cookies from Redis.
    """
    return httpx.AsyncClient(
        base_url=settings.BASE_URL,         # https://izone.sunway.edu.my
        headers=BASE_HEADERS,
        cookies=cookies or {},
        follow_redirects=True,              # handles 302 back to /login
        timeout=httpx.Timeout(10.0),
    )


def inject_cookies(
    client: httpx.AsyncClient,
    cookies: dict
) -> httpx.AsyncClient:
    """
    Injects fresh cookies into an existing client —
    used after loading session from Redis.
    """
    client.cookies.update(cookies)
    return client


def extract_cookies(client: httpx.AsyncClient) -> dict:
    """
    Pulls only the auth-relevant cookies and ignores GA noise.
    Called after login and after every ping to catch rotated cookies.
    """
    return {
        "BNES_ci_session": client.cookies.get("BNES_ci_session"),
        "BNES_PHPSESSID":  client.cookies.get("BNES_PHPSESSID"),
    }


def is_session_alive(response: httpx.Response) -> bool:
    """
    Detects if the server silently redirected us to the login page.
    httpx follows redirects automatically, so we check the final URL.
    """
    return "/login" not in str(response.url)