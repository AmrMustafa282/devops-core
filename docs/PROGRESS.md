# Progress Log

One section per phase. Each section records what the phase taught me and the
exact commands a future me can use to verify it still works.

---

## Phase 1 — Git workflow

**Concept.** Version control records every change as a reviewable commit, and a
branch + pull-request workflow keeps `main` releasable while work happens in
isolation. Branch protection turns that convention into an enforced rule, so
nothing reaches `main` without review and green checks.

**What was built**

- Repository scaffolding: `README.md`, `.gitignore`, PR template.
- Documented branching rule (`main` protected, `phase-<n>-<slug>` branches,
  Conventional Commits, squash merge).
- `Makefile` with placeholder `test`, `build`, `up`, `down` targets.
- This progress log.

**What I learned**

- A PR template lives at `.github/PULL_REQUEST_TEMPLATE.md`; GitHub inserts it
  into the description automatically for every new PR.
- `.gitignore` order matters: ignore `.env*`, then explicitly re-include
  `.env.example` with `!.env.example`.
- Branch protection is a repository setting, not a file, so it cannot be
  versioned — it must be configured once per repository.

**How to verify**

```bash
make help                 # lists test / build / up / down
git branch --show-current # phase-1-git-workflow
```

On GitHub (<https://github.com/AmrMustafa282/devops-core>):

1. Open a new PR → the checklist from the PR template is pre-filled.
2. Try pushing directly to `main` → rejected with `GH006` because branch
   protection is enforced, including for admins.
3. Settings → Branches → `main`: require a PR, linear history, no force pushes
   or deletions, conversation resolution required.

**Status:** ✅ done. Phase 1 PR:
<https://github.com/AmrMustafa282/devops-core/pull/1>. CI is intentionally
not a required check yet; it is added in Phase 4.

---

## Phase 2 — App and tests

**Concept.** Automated tests encode expected behavior so later phases can change
the container, pipeline, or cluster without guessing whether the app still
works. Unit tests cover pure logic; API tests exercise the real HTTP contract
through FastAPI's test client. A linter catches style and likely-bug issues
before a reviewer has to.

**What was built**

- `POST /urls` creates a seven-character code and returns the short URL.
- `GET /{code}` returns a `307` redirect, or `404` for unknown codes.
- `GET /health` returns `{"status":"ok"}`.
- SQLAlchemy model + PostgreSQL driver (`psycopg`), configured by
  `DATABASE_URL`; SQLite is the zero-setup fallback for local runs/tests.
- Six pytest tests (two unit, four API) covering code generation, health,
  create-and-follow, invalid URLs, and unknown codes.
- Ruff configuration in `pyproject.toml`; `make lint` wraps it.
- `make install`, `make test`, `make lint`, and `make format`.

**What I learned**

- FastAPI's `Depends(get_db)` gives each request its own SQLAlchemy session and
  closes it afterwards.
- Pydantic's `HttpUrl` rejects malformed URLs at the edge with a `422`, before
  any database work happens.
- Dropping and recreating tables per test keeps API tests isolated while still
  using the same ORM code as production.
- Tests use SQLite for speed; the same SQLAlchemy model runs on PostgreSQL by
  changing `DATABASE_URL` (Phase 3 proves it in Compose).

**How to verify**

```bash
make install
make test    # 6 passed
make lint    # All checks passed!
```

Manual smoke test (SQLite fallback):

```bash
uvicorn app.main:app --port 8001
curl -s localhost:8001/health
curl -s -X POST localhost:8001/urls -H "Content-Type: application/json" \
  -d '{"url":"https://example.com/hello"}'
curl -i localhost:8001/<code>   # 307 -> https://example.com/hello
```

**Status:** ✅ done. Phase 2 PR:
<https://github.com/AmrMustafa282/devops-core/pull/2>.

