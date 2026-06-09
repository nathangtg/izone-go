from fastapi import APIRouter, HTTPException

from app.models.requests import LoginRequest
from app.api.service import scrape_checkin, scrape_profile, scrape_timetable, scrape_all
from scraper.parser.profile import ProfileResponse
from scraper.parser.timetable import TimetableResponse
from scraper.parser.icheckin import CheckinHistoryItem
from pydantic import BaseModel

router = APIRouter()


class FullResponse(BaseModel):
    profile: ProfileResponse
    timetable: TimetableResponse
    checkin: list[CheckinHistoryItem]


@router.post("/login")
async def login(req: LoginRequest):
    """Verify credentials are valid by performing a login."""
    from app.api.service import verify_login
    result = await verify_login(req.username, req.password)
    if not result:
        raise HTTPException(status_code=401, detail="Invalid credentials")
    return {"status": "ok", "message": "Login successful"}


@router.post("/profile", response_model=ProfileResponse)
async def get_profile(req: LoginRequest):
    """Login and return the parsed student profile."""
    try:
        return await scrape_profile(req.username, req.password)
    except PermissionError as e:
        raise HTTPException(status_code=401, detail=str(e))
    except ValueError as e:
        raise HTTPException(status_code=502, detail=str(e))


@router.post("/timetable", response_model=TimetableResponse)
async def get_timetable(req: LoginRequest):
    """Login and return the parsed timetable."""
    try:
        return await scrape_timetable(req.username, req.password)
    except PermissionError as e:
        raise HTTPException(status_code=401, detail=str(e))
    except ValueError as e:
        raise HTTPException(status_code=502, detail=str(e))

@router.post("/checkin", response_model=ProfileResponse)
async def checkin(req: LoginRequest):
    """Perform a check-in and return the updated profile."""
    try:
        return await scrape_checkin(req.username, req.password)
    except PermissionError as e:
        raise HTTPException(status_code=401, detail=str(e))
    except ValueError as e:
        raise HTTPException(status_code=502, detail=str(e))

@router.post("/all", response_model=FullResponse)
async def get_all(req: LoginRequest):
    """Login and return both profile and timetable in one call."""
    try:
        profile, timetable = await scrape_all(req.username, req.password)
        return FullResponse(profile=profile, timetable=timetable)
    except PermissionError as e:
        raise HTTPException(status_code=401, detail=str(e))
    except ValueError as e:
        raise HTTPException(status_code=502, detail=str(e))
