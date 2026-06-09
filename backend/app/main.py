from contextlib import asynccontextmanager
import uvicorn
from fastapi import FastAPI
from fastapi.openapi.utils import get_openapi

from app.api import api_router
from app.core.redis import init_redis


@asynccontextmanager
async def lifespan(app: FastAPI):
    await init_redis()
    yield


app = FastAPI(title="iZone-Go API", lifespan=lifespan)
app.include_router(api_router)


def _custom_openapi():
    if app.openapi_schema:
        return app.openapi_schema

    schema = get_openapi(
        title=app.title,
        version="1.0.0",
        description=(
            "Call **POST /auth/login** first, copy the `token` value, "
            "then click **Authorize** and enter it."
        ),
        routes=app.routes,
    )

    # FastAPI's HTTPBearer dependency auto-names the security requirement
    # as "HTTPBearer" on each operation. the scheme declaration must use the
    # same key so Swagger UI links them and injects the token automatically
    schema.setdefault("components", {})
    schema["components"]["securitySchemes"] = {
        "HTTPBearer": {
            "type": "http",
            "scheme": "bearer",
            "bearerFormat": "iZone session token",
        }
    }

    app.openapi_schema = schema
    return schema


app.openapi = _custom_openapi


@app.get("/", tags=["health"])
async def root():
    return {"status": "ok", "service": "izone-go"}


if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)
