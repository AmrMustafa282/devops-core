"""FastAPI application: create short links, follow them, report health."""

from __future__ import annotations

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import Depends, FastAPI, HTTPException, status
from fastapi.responses import RedirectResponse
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from sqlalchemy.orm import Session

from .config import get_settings
from .database import Base, engine, get_db
from .metrics import instrument
from .models import ShortURL
from .schemas import URLCreate, URLResponse
from .shortener import generate_code

settings = get_settings()

# Both app replicas create the schema at startup. On a fresh database that
# races and one replica fails with a duplicate pg_type error, so PostgreSQL
# callers take a transaction-scoped advisory lock first. The second process
# then finds the tables already present and create_all is a no-op.
_SCHEMA_LOCK_ID = 827_346


def _create_schema() -> None:
    if engine.dialect.name == "postgresql":
        with engine.begin() as connection:
            connection.execute(
                text("SELECT pg_advisory_xact_lock(:lock_id)"),
                {"lock_id": _SCHEMA_LOCK_ID},
            )
            Base.metadata.create_all(bind=connection)
    else:
        Base.metadata.create_all(bind=engine)


@asynccontextmanager
async def lifespan(_: FastAPI) -> AsyncIterator[None]:
    # good enough for this learning project; a real service would use Alembic.
    _create_schema()
    yield


app = FastAPI(
    title="DevOps Core URL Shortener",
    description="A tiny URL shortener used to learn the DevOps lifecycle.",
    version="0.1.0",
    lifespan=lifespan,
)

instrument(app)


@app.get("/health", tags=["system"])
def health() -> dict[str, str]:
    """Liveness: the process is up. Does not depend on the database."""
    return {"status": "ok", "version": settings.app_version}


@app.get("/ready", tags=["system"])
def ready(db: Session = Depends(get_db)) -> dict[str, str]:
    """Readiness: the process can serve traffic, including a database round-trip."""
    try:
        db.execute(text("SELECT 1"))
    except SQLAlchemyError as exc:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="database unavailable",
        ) from exc
    return {"status": "ready", "version": settings.app_version}


@app.post(
    "/urls",
    response_model=URLResponse,
    status_code=status.HTTP_201_CREATED,
    tags=["urls"],
)
def create_short_url(payload: URLCreate, db: Session = Depends(get_db)) -> URLResponse:
    """Create a unique short code for the submitted URL."""

    target_url = str(payload.url)
    for _ in range(5):
        code = generate_code(settings.code_length)
        db.add(ShortURL(code=code, target_url=target_url))
        try:
            db.commit()
        except IntegrityError:
            # extremely unlikely collision; try again with a new code.
            db.rollback()
            continue
        return URLResponse(
            code=code,
            short_url=f"{settings.base_url}/{code}",
            target_url=target_url,
        )

    raise HTTPException(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        detail="Could not allocate a unique short code",
    )


@app.get("/{code}", tags=["urls"])
def follow_short_url(code: str, db: Session = Depends(get_db)) -> RedirectResponse:
    """Redirect a short code to its destination."""

    record = db.get(ShortURL, code)
    if record is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Short link not found")
    return RedirectResponse(url=record.target_url, status_code=status.HTTP_307_TEMPORARY_REDIRECT)
