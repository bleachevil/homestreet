from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    host: str = "0.0.0.0"
    port: int = 8080
    jwt_secret: str = "dev-change-me"
    jwt_expire_days: int = 30
    cors_origins: str = "*"
    auth_allow_mock: bool = True
    apple_bundle_id: str = "com.homelife.homelife"
    database_url: str = "sqlite:///./homestreet.db"
    upload_dir: str = "./uploads"
    gcs_bucket: str = ""
    pilot_admin_token: str = "pilot-dev-token"
    deletion_cooling_days: int = 30


@lru_cache
def get_settings() -> Settings:
    return Settings()