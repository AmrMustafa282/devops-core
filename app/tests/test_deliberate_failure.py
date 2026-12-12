"""Temporary Phase 4 acceptance check: this test must fail in CI."""

from __future__ import annotations


def test_deliberate_failure() -> None:
    assert 1 == 2, "intentional failure: CI should block this PR"
