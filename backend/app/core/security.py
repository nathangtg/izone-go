import secrets
import json
from app.core.config import settings
from app.core.redis import get_redis

_PREFIX = "session:"


def _key(token: str) -> str:
    return f"{_PREFIX}{token}"


def generate_token() -> str:
    return "izg_" + secrets.token_urlsafe(32)


async def store_session(token: str, cookies: dict) -> None:
    r = get_redis()
    await r.set(_key(token), json.dumps(cookies), ex=settings.SESSION_TTL)


async def load_session(token: str) -> dict | None:
    r = get_redis()
    raw = await r.get(_key(token))
    if raw is None:
        return None
    return json.loads(raw)


async def delete_session(token: str) -> None:
    r = get_redis()
    await r.delete(_key(token))
