import httpx
from scraper.httpc.client import is_session_alive
from app.core.config import settings


class BaseEndpoint:
    """
    Base class for all izone endpoint scrapers.
    Handles common fetch logic, redirect detection, and error handling.
    """

    def __init__(self, client: httpx.AsyncClient):
        self.client  = client
        self.base_url = settings.BASE_URL

    async def _get(self, path: str, referer: str | None = None) -> str:
        """
        Performs a GET request and returns raw HTML.
        Raises SessionExpiredException if redirected to login.
        Raises httpx.HTTPStatusError on non-2xx responses.
        """
        headers = {"Referer": referer} if referer else {}

        response = await self.client.get(path, headers=headers)
        response.raise_for_status()

        if not is_session_alive(response):
            raise SessionExpiredException(f"Session expired on GET {path}")

        return response.text

    async def _post(self, path: str, data: dict, referer: str | None = None) -> str:
        """
        Performs a form-encoded POST and returns raw HTML.
        Raises SessionExpiredException if redirected to login.
        Raises httpx.HTTPStatusError on non-2xx responses.
        """
        headers = {"Referer": referer} if referer else {}

        response = await self.client.post(path, data=data, headers=headers)
        response.raise_for_status()

        if not is_session_alive(response):
            raise SessionExpiredException(f"Session expired on POST {path}")

        return response.text


class SessionExpiredException(Exception):
    """Raised when izone silently redirects to /login."""
    pass