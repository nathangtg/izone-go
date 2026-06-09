from typing import AsyncGenerator

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
import httpx

from scraper.httpc.client import build_client
from app.core.security import load_session

_bearer = HTTPBearer()


async def get_session(
    credentials: HTTPAuthorizationCredentials = Depends(_bearer),
) -> AsyncGenerator[httpx.AsyncClient, None]:
    """
    Resolves a Bearer token to an authenticated httpx client.

    Reads iZone session cookies from Redis, builds a client with them
    pre-loaded, and closes it when the request completes.
    Raises 401 if the token is unknown or expired.
    """
    token = credentials.credentials
    cookies = await load_session(token)

    if cookies is None:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Session not found or expired — please log in again",
        )

    client = build_client(cookies=cookies)
    try:
        yield client
    finally:
        await client.aclose()
