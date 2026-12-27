"""Application configuration classes loaded from environment variables."""

import os
from datetime import timedelta
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent


class Config:
    """Base configuration shared across environments."""

    APP_NAME = "Vellan360"
    APP_VERSION = "2.0.0"

    SECRET_KEY = os.getenv("SECRET_KEY", "dev-insecure-secret-change-in-production")
    JWT_SECRET_KEY = os.getenv("JWT_SECRET_KEY", SECRET_KEY)
    JWT_EXPIRATION_HOURS = int(os.getenv("JWT_EXPIRATION_HOURS", "24"))
    JWT_EXPIRATION_DELTA = timedelta(hours=JWT_EXPIRATION_HOURS)

    _IS_CLOUD_RUN = bool(os.getenv("K_SERVICE"))
    _DEFAULT_DB = (
        "sqlite:////tmp/vellan360.db"
        if _IS_CLOUD_RUN
        else f"sqlite:///{(BASE_DIR / 'instance' / 'vellan360.db').as_posix()}"
    )
    SQLALCHEMY_DATABASE_URI = os.getenv("DATABASE_URL", _DEFAULT_DB)
    SQLALCHEMY_TRACK_MODIFICATIONS = False
    SQLALCHEMY_ENGINE_OPTIONS = {"pool_pre_ping": True}

    CORS_ORIGINS = os.getenv("CORS_ORIGINS", "*")

    _DEFAULT_UPLOADS = "/tmp/uploads" if _IS_CLOUD_RUN else str(BASE_DIR / "uploads")
    UPLOAD_FOLDER = os.getenv("UPLOAD_FOLDER", _DEFAULT_UPLOADS)
    MAX_CONTENT_LENGTH = int(os.getenv("MAX_CONTENT_LENGTH_MB", "10")) * 1024 * 1024
    ALLOWED_IMAGE_EXTENSIONS = {"png", "jpg", "jpeg", "webp"}

    # External API keys are read strictly from environment variables (never hardcoded)
    OPENWEATHER_API_KEY = os.getenv("OPENWEATHER_API_KEY", "").strip()
    OPENWEATHER_BASE_URL = "https://api.openweathermap.org/data/2.5"
    OPENWEATHER_TIMEOUT_SECONDS = 8

    AI_PROVIDER = os.getenv("AI_PROVIDER", "none").strip().lower()
    OPENAI_API_KEY = os.getenv("OPENAI_API_KEY", "").strip()
    OPENAI_MODEL = os.getenv("OPENAI_MODEL", "gpt-4o-mini").strip()
    GEMINI_API_KEY = os.getenv("GEMINI_API_KEY", "").strip()
    GEMINI_MODEL = os.getenv("GEMINI_MODEL", "gemini-2.0-flash").strip()

    SEED_DEMO_ACCOUNT = os.getenv("SEED_DEMO_ACCOUNT", "true").lower() in ("1", "true", "yes")
    JSON_SORT_KEYS = False


class DevelopmentConfig(Config):
    """Local development configuration."""

    DEBUG = True


class TestingConfig(Config):
    """Isolated in-memory SQLite testing configuration."""

    TESTING = True
    DEBUG = False
    SQLALCHEMY_DATABASE_URI = "sqlite:///:memory:"
    SECRET_KEY = "test-secret-key-for-vellan360"
    JWT_SECRET_KEY = "test-jwt-secret-key-for-vellan360"
    OPENWEATHER_API_KEY = ""
    AI_PROVIDER = "none"
    OPENAI_API_KEY = ""
    GEMINI_API_KEY = ""
    WTF_CSRF_ENABLED = False


class ProductionConfig(Config):
    """Production configuration."""

    DEBUG = False
    TESTING = False
    SEED_DEMO_ACCOUNT = os.getenv("SEED_DEMO_ACCOUNT", "false").lower() in ("1", "true", "yes")


CONFIG_MAP = {
    "development": DevelopmentConfig,
    "testing": TestingConfig,
    "production": ProductionConfig,
}
