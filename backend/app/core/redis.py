import redis.asyncio as redis
from app.core.config import settings

client: redis.Redis = None

async def init_redis():
    global client
    client = redis.from_url(settings.REDIS_URL)

def get_redis() -> redis.Redis:
    return client