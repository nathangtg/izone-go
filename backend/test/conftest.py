import pytest
import httpx
from bs4 import BeautifulSoup

import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from scraper.httpc.client import build_client, extract_cookies, is_session_alive
from scraper.auth.session import is_valid
from app.core.config import settings


async def _login(client: httpx.AsyncClient) -> None:
    """Full login sequence: GET page, extract token, POST credentials."""
    username = settings.IZONE_USERNAME
    password = settings.IZONE_PASSWORD

    if not username or not password:
        pytest.skip("IZONE_USERNAME and IZONE_PASSWORD env vars required")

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
        pytest.fail(f"Login failed — cookies: {cookies}")


@pytest.fixture()
async def auth_client():
    """
    Function-scoped authenticated client.
    Fresh client + fresh login per test — avoids event loop binding issues.
    """
    client = build_client()
    await _login(client)

    warmup = await client.get("/dashboard", headers={
        "Referer": "https://izone.sunway.edu.my/"
    })

    if not is_session_alive(warmup):
        await client.aclose()
        pytest.fail("Session dead after login warmup")

    yield client

    await client.aclose()
