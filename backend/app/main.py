from fastapi import FastAPI
import uvicorn

from app.api import api_router

app = FastAPI(title="iZone Scraper API")

app.include_router(api_router)


@app.get("/")
async def root():
    return {"status": "ok", "service": "izone-scraper"}


if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)