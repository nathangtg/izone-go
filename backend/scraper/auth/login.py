from scraper.httpc.client import build_client, extract_cookies
from pydantic import BaseModel


class UserLogin(BaseModel):
    username: str
    password: str

client = build_client()

async def login(user: UserLogin) -> dict:
    """
    Logs in with the provided credentials and returns the auth cookies.
    """
    payload = {
        "username": user.username,
        "password": user.password,
    }
    response = await client.post("/login", data=payload)
    response.raise_for_status()  # raises if login failed (e.g. 401)
    return extract_cookies(client)