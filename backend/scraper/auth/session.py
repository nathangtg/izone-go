import json
from app.core.redis import get_redis
from app.core.config import settings


SESSION_KEY = lambda username: f"session:{username}"


async def save_session(username: str, cookies: dict) -> None:
    """
    Persists auth cookies to Redis after a successful login.
    """
    r = get_redis()
    await r.setex(
        SESSION_KEY(username),
        settings.SESSION_TTL,       # e.g. 86400 = 24hrs
        json.dumps(cookies)
    )


async def load_session(username: str) -> dict | None:
    """
    Loads cookies from Redis. Returns None if session doesn't exist or expired.
    """
    r = get_redis()
    raw = await r.get(SESSION_KEY(username))
    if not raw:
        return None
    return json.loads(raw)


async def refresh_session(username: str, cookies: dict) -> None:
    """
    Overwrites cookies and resets TTL — called after every successful scrape.
    Server may rotate cookies so we always store the latest.
    """
    await save_session(username, cookies)


async def delete_session(username: str) -> None:
    """
    Called on logout or when session is confirmed dead.
    """
    r = get_redis()
    await r.delete(SESSION_KEY(username))


async def session_exists(username: str) -> bool:
    """
    Quick check before attempting a scrape — avoids unnecessary httpx calls.
    """
    r = get_redis()
    return await r.exists(SESSION_KEY(username)) == 1


def is_valid(cookies: dict) -> bool:
    """
    Validates the cookie dict has both required keys and non-null values.
    Called right after login() returns.
    """
    return bool(
        cookies.get("BNES_ci_session") and
        cookies.get("BNES_PHPSESSID")
    )