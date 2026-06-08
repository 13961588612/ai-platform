from pydantic_settings import BaseSettings, SettingsConfigDict

VALID_APP_CODES = frozenset(
    {"standalone-web", "wework-app", "wework-bot", "erp-embed-web"}
)


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=(".env", ".env.local"), extra="ignore")

    app_env: str = "dev"
    bff_host: str = "0.0.0.0"
    bff_port: int = 8000
    auth_mode: str = "mock"
    openharness_url: str = "http://localhost:8081"
    database_url: str = "postgresql://ai:ai@localhost:5432/ai_platform"
    redis_url: str = "redis://localhost:6379/0"
    log_level: str = "DEBUG"


settings = Settings()
