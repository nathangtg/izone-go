from pydantic_settings import BaseSettings

class Settings(BaseSettings):
    BASE_URL: str = "https://izone.sunway.edu.my"
    REDIS_URL: str = "redis://localhost:6379"
    SESSION_TTL: int = 86400      # 24 hours
    PING_INTERVAL_MINUTES: int = 10

    IZONE_USERNAME: str = ""
    IZONE_PASSWORD: str = ""

    class Config:
        env_file = ".env"

settings = Settings()