from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    BASE_URL: str = "https://izone.sunway.edu.my"
    REDIS_URL: str = "redis://localhost:6379"
    SESSION_TTL: int = 86400
    PING_INTERVAL_MINUTES: int = 10

    IZONE_USERNAME: str = ""
    IZONE_PASSWORD: str = ""

    model_config = SettingsConfigDict(
        env_file=".env",
        extra="ignore"
    )

settings = Settings()
