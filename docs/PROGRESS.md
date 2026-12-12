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

On GitHub:

1. Open a new PR → the checklist from the PR template is pre-filled.
2. Try pushing directly to `main` → rejected when branch protection is on.
3. Open a PR with a failing check → merge button is disabled.

**Status:** local scaffolding done; awaiting the GitHub repository and branch
protection (human step).
