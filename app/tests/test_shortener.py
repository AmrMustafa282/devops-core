"""Unit tests for short-code generation."""

from __future__ import annotations

from app.shortener import ALPHABET, generate_code


def test_generate_code_has_requested_length() -> None:
    assert len(generate_code(10)) == 10


def test_generate_code_uses_safe_alphabet() -> None:
    code = generate_code(64)
    assert set(code) <= set(ALPHABET)
