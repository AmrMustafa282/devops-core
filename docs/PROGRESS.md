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
