"""Short-code generation."""

from __future__ import annotations

import secrets
import string

ALPHABET = string.ascii_letters + string.digits


def generate_code(length: int = 7) -> str:
    """Return a cryptographically random alphanumeric code."""

    if length < 1:
        raise ValueError("length must be at least 1")
    return "".join(secrets.choice(ALPHABET) for _ in range(length))
