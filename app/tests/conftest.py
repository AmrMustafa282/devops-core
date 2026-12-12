"""Test configuration: point the app at a throwaway SQLite database."""

from __future__ import annotations

import os
from collections.abc import Iterator

os.environ.setdefault("DATABASE_URL", "sqlite:///./.test_shortener.db")
os.environ.setdefault("BASE_URL", "http://testserver")
os.environ.setdefault("CODE_LENGTH", "7")

import pytest  # noqa: E402
from app.database import Base, engine  # noqa: E402
from app.main import app  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402


@pytest.fixture()
def client() -> Iterator[TestClient]:
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)
    with TestClient(app) as test_client:
        yield test_client
    Base.metadata.drop_all(bind=engine)
