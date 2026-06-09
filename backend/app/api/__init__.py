from fastapi import APIRouter
from .routes import router as scraper_router

api_router = APIRouter()
api_router.include_router(scraper_router)
