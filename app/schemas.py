"""Request and response schemas."""

from __future__ import annotations

from pydantic import BaseModel, HttpUrl


class URLCreate(BaseModel):
    url: HttpUrl


class URLResponse(BaseModel):
    code: str
    short_url: str
    target_url: str
