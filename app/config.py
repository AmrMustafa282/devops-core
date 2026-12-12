"""Environment-backed application settings."""

from __future__ import annotations

import os
from dataclasses import dataclass, field
from functools import lru_cache


def _env(name: str, default: str) -> str:
    return os.getenv(name, default)


@dataclass(frozen=True)
class Settings:
    """Configuration read from the environment at process start."""

    database_url: str = field(default_factory=lambda: _env("DATABASE_URL", "sqlite:///./shortener.db"))
    base_url: str = field(
        default_factory=lambda: _env("BASE_URL", "http://localhost:8000").rstrip("/")
    )
    code_length: int = field(default_factory=lambda: int(_env("CODE_LENGTH", "7")))
    app_version: str = field(default_factory=lambda: _env("APP_VERSION", "0.8.0"))


@lru_cache
def get_settings() -> Settings:
    return Settings()
