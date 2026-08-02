import httpx
from fastapi import APIRouter, Depends, HTTPException, Response
from pydantic import BaseModel

from app.models.requests import LoginRequest, CheckinRequest
from app.dependencies import get_session
from app.api.service import (
    create_session,
    fetch_profile,
    fetch_timetable,
    fetch_exam_timetable,
    fetch_exam_results,
    fetch_progress_report,
    fetch_attendance,
    fetch_checkin_history,
    fetch_checkin_now,
    fetch_all,
    fetch_finance,
    InvalidCredentialsError,
)

from scraper.parser.profile import ProfileResponse
from scraper.parser.timetable import TimetableResponse
from scraper.parser.exam_timetable import ExamTimetableResponse
from scraper.parser.exam_results import ExamResultsResponse
from scraper.parser.icheckin import CheckinHistoryItem, CheckinResponse
from scraper.parser.finance import FinanceResponse
from scraper.parser.attendance import AttendanceResponse
from scraper.endpoints.base import SessionExpiredException

router = APIRouter()


class TokenResponse(BaseModel):
    token: str
    token_type: str = "bearer"


class CheckinCodeRequest(BaseModel):
    checkin_code: str


class FullResponse(BaseModel):
    profile:        ProfileResponse
    timetable:      TimetableResponse
    exam_timetable: ExamTimetableResponse
    checkin:        list[CheckinHistoryItem]


# Auth

@router.post("/auth/login", response_model=TokenResponse, tags=["auth"])
async def login(req: LoginRequest):
    """
    Login with student credentials.
    Returns a Bearer token to use in all subsequent requests.
    Swagger: click **Authorize** and paste the token value.
    """
    try:
        token = await create_session(req.username, req.password)
        return TokenResponse(token=token)
    except InvalidCredentialsError as e:
        raise HTTPException(
            status_code=401,
            detail={
                "error":        e.message,
                "max_attempts": e.max_attempts,
            },
        )
    except PermissionError as e:
        raise HTTPException(status_code=401, detail=str(e))



# ── Scraped data (all require Bearer token) ───────────────────────────────────

def _scraper_error(e: Exception) -> HTTPException:
    if isinstance(e, SessionExpiredException):
        return HTTPException(status_code=401, detail="Session expired — please log in again")
    if isinstance(e, httpx.HTTPStatusError):
        return HTTPException(status_code=502, detail=f"Upstream error: {e.response.status_code}")
    return HTTPException(status_code=502, detail=str(e))


@router.get("/profile", response_model=ProfileResponse, tags=["scraper"])
async def get_profile(client: httpx.AsyncClient = Depends(get_session)):
    """Return the authenticated student's profile."""
    try:
        return await fetch_profile(client)
    except (ValueError, SessionExpiredException, httpx.HTTPStatusError) as e:
        raise _scraper_error(e)


@router.get("/timetable", response_model=TimetableResponse, tags=["scraper"])
async def get_timetable(client: httpx.AsyncClient = Depends(get_session)):
    """Return the authenticated student's timetable."""
    try:
        return await fetch_timetable(client)
    except (ValueError, SessionExpiredException, httpx.HTTPStatusError) as e:
        raise _scraper_error(e)


@router.get("/checkin", response_model=list[CheckinHistoryItem], tags=["scraper"])
async def get_checkin_history(client: httpx.AsyncClient = Depends(get_session)):
    """Return the authenticated student's check-in history."""
    try:
        return await fetch_checkin_history(client)
    except (ValueError, SessionExpiredException, httpx.HTTPStatusError) as e:
        raise _scraper_error(e)


@router.post("/checkin/now", response_model=CheckinResponse, tags=["scraper"])
async def checkin_now(
    req: CheckinCodeRequest,
    client: httpx.AsyncClient = Depends(get_session),
):
    """Submit a check-in code."""
    try:
        return await fetch_checkin_now(client, req.checkin_code)
    except (ValueError, SessionExpiredException, httpx.HTTPStatusError) as e:
        raise _scraper_error(e)


@router.get("/exam-timetable", response_model=ExamTimetableResponse, tags=["scraper"])
async def get_exam_timetable(client: httpx.AsyncClient = Depends(get_session)):
    """Return the authenticated student's exam timetable."""
    try:
        return await fetch_exam_timetable(client)
    except (ValueError, SessionExpiredException, httpx.HTTPStatusError) as e:
        raise _scraper_error(e)


@router.get("/finance", response_model=FinanceResponse, tags=["scraper"])
async def get_finance(client: httpx.AsyncClient = Depends(get_session)):
    """Return the authenticated student's finance information."""
    try:
        return await fetch_finance(client)
    except (ValueError, SessionExpiredException, httpx.HTTPStatusError) as e:
        raise _scraper_error(e)


@router.get("/exam-results", response_model=ExamResultsResponse, tags=["scraper"])
async def get_exam_results(client: httpx.AsyncClient = Depends(get_session)):
    """Return the authenticated student's exam results for all semesters."""
    try:
        return await fetch_exam_results(client)
    except (ValueError, SessionExpiredException, httpx.HTTPStatusError) as e:
        raise _scraper_error(e)


@router.get("/exam-results/download", tags=["scraper"])
async def download_progress_report(
    url: str,
    client: httpx.AsyncClient = Depends(get_session),
):
    """
    Download the progress report PDF file for a given progress_report_url.
    Returns binary PDF bytes.
    """
    try:
        pdf_bytes = await fetch_progress_report(client, url)
        return Response(
            content=pdf_bytes,
            media_type="application/pdf",
            headers={"Content-Disposition": 'attachment; filename="progress_report.pdf"'},
        )
    except (ValueError, SessionExpiredException, httpx.HTTPStatusError) as e:
        raise _scraper_error(e)



@router.get("/attendance", response_model=AttendanceResponse, tags=["scraper"])
async def get_attendance(client: httpx.AsyncClient = Depends(get_session)):
    """Return the authenticated student's absence records."""
    try:
        return await fetch_attendance(client)
    except (ValueError, SessionExpiredException, httpx.HTTPStatusError) as e:
        raise _scraper_error(e)


@router.get("/all", response_model=FullResponse, tags=["scraper"])
async def get_all(client: httpx.AsyncClient = Depends(get_session)):
    """Return profile, timetable, exam timetable, and check-in history in one call."""
    try:
        profile, timetable, exam_timetable, checkin = await fetch_all(client)
        return FullResponse(
            profile=profile,
            timetable=timetable,
            exam_timetable=exam_timetable,
            checkin=checkin,
        )
    except (ValueError, SessionExpiredException, httpx.HTTPStatusError) as e:
        raise _scraper_error(e)
