# DevOps Core — URL Shortener

![CI](https://github.com/AmrMustafa282/devops-core/actions/workflows/ci.yml/badge.svg)

A deliberately small URL shortener used as a vehicle to learn the core DevOps
loop end to end:

> **code → test → container → CI → IaC → deploy → monitor**

Every phase is self-contained, runs locally, and costs nothing.

## Stack

| Layer | Tooling |
| --- | --- |
| App | Python 3.12+, FastAPI, PostgreSQL, SQLAlchemy |
| Tests / lint | pytest, ruff |
| Containers | Docker, Docker Compose |
| CI/CD | GitHub Actions, GHCR |
| Infrastructure | Terraform + kind (local Kubernetes) |
| Orchestration | Kubernetes (plain YAML) |
| Monitoring | Prometheus + Grafana |

## Roadmap

| Phase | Topic | Status |
| --- | --- | --- |
| 1 | Git workflow | ✅ done |
| 2 | App and tests | ✅ done |
| 3 | Docker | ✅ done |
| 4 | CI pipeline | ✅ done |
| 5 | Infrastructure as Code | ✅ done |
| 6 | Kubernetes and deployment | ⬜ planned |
| 7 | Monitoring | ⬜ planned |
| 8 | Wrap-up | ⬜ planned |

See [docs/PROGRESS.md](docs/PROGRESS.md) for the learning log and
[plan.md](plan.md) for the full brief.

## Branching workflow

`main` is the only long-lived branch and is protected:

1. Create a feature branch from `main`, named `phase-<n>-<short-slug>`
   (for example `phase-2-app-and-tests`).
2. Commit in small steps using
   [Conventional Commits](https://www.conventionalcommits.org/)
   (`feat:`, `fix:`, `test:`, `docs:`, `chore:`, `ci:`, …).
3. Push the branch and open a Pull Request into `main`. The PR template
   (`/.github/PULL_REQUEST_TEMPLATE.md`) is added automatically.
4. CI must be green and the PR must be reviewed before merging.
5. Merge with a squash merge, then delete the branch.

Direct pushes to `main` are blocked; every change arrives through a PR.

## Repository layout

```text
.
├── app/                  # FastAPI application + tests
├── .github/
│   ├── PULL_REQUEST_TEMPLATE.md
│   └── workflows/        # CI pipeline (Phase 4)
├── terraform/            # kind cluster + namespace (Phase 5)
├── k8s/                  # Kubernetes manifests (Phase 6)
├── monitoring/           # Prometheus/Grafana config (Phase 7)
├── docs/PROGRESS.md      # what I learned, per phase
├── Dockerfile            # non-root app image
├── .dockerignore
├── docker-compose.yml    # app + postgres, named volume
├── .env.example          # documented config, no secrets
├── Makefile              # test / build / up / down
└── README.md
```

## Quickstart with Docker

Requires Docker Desktop (or another Docker Engine with Compose v2).

```bash
cp .env.example .env   # local config; .env is gitignored
make up                # build the image, start postgres, wait for health
make ps                # both containers should be healthy
```

The app is published on <http://127.0.0.1:8000> (IPv4 loopback only).
Create and follow a link:

```bash
curl -s -X POST http://127.0.0.1:8000/urls \
  -H "Content-Type: application/json" \
  -d '{"url":"https://example.com/hello"}'
# {"code":"JhovStx","short_url":"http://127.0.0.1:8000/JhovStx",...}
curl -i http://127.0.0.1:8000/JhovStx   # 307 -> https://example.com/hello
```

PowerShell's `curl` alias mangles inline JSON; use the real `curl.exe` with a
body file, or:

```powershell
Invoke-RestMethod -Method Post -Uri http://127.0.0.1:8000/urls `
  -ContentType application/json -Body '{"url":"https://example.com/hello"}'
```

`make down` stops the stack but keeps the named `postgres_data` volume, so
links survive a restart. `docker compose down -v` is destructive: it also
deletes the database volume.

## API

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/health` | Liveness check, returns `{"status":"ok"}` |
| `POST` | `/urls` | Create a short link from `{"url": "https://..."}` |
| `GET` | `/{code}` | `307` redirect to the target URL |

Interactive docs: <http://127.0.0.1:8000/docs>.

## Continuous Integration

`.github/workflows/ci.yml` runs on every pull request and on pushes to `main`:

1. **Lint** — `ruff check app`
2. **Test** — the full pytest suite against a PostgreSQL 16 service container
3. **Build image** — builds the Docker image (no push on PRs)

`Lint` and `Test` are required status checks on `main`, so a red run keeps the
merge button disabled. On pushes to `main`, the build job logs in to GHCR and
publishes:

- `ghcr.io/amrmustafa282/devops-core:<commit-sha>`
- `ghcr.io/amrmustafa282/devops-core:latest`

The gate was verified with a deliberately failing test: the PR reported
`mergeStateStatus: BLOCKED`, then returned to `CLEAN` once the test was removed.

## Infrastructure as Code

`terraform/` describes a local Kubernetes cluster (kind) and a `dev` namespace.
Nothing is hand-created; the same files can rebuild or remove the environment.

Requires Terraform 1.7+, `kind`, `kubectl`, and Docker.

```bash
make tf-init      # download the tehcyx/kind provider
make tf-plan      # review the planned changes
make tf-apply     # create the devops-core cluster and dev namespace
make tf-output    # cluster name, context, kubeconfig path, namespace
make tf-destroy   # delete the cluster (destructive)
```

Terraform writes a dedicated kubeconfig to `~/.kube/devops-core-config`; it does
not touch your default `~/.kube/config`. Inspect the result with:

```bash
kubectl --kubeconfig ~/.kube/devops-core-config get nodes
kubectl --kubeconfig ~/.kube/devops-core-config get namespace dev
```

State and provider binaries are gitignored (`*.tfstate*`, `.terraform/`). The
acceptance check ran `destroy` then `apply` and recreated the same v1.34.8
single-node cluster plus the `dev` namespace.

## Local Python (no Docker)

Requires Python 3.12+.

```bash
make install        # create .venv and install runtime + dev dependencies
make test           # pytest
make lint           # ruff
.venv/Scripts/python.exe -m uvicorn app.main:app --reload   # Windows
# .venv/bin/python -m uvicorn app.main:app --reload         # macOS/Linux
```

Without `DATABASE_URL`, the app falls back to SQLite, so tests and local runs
need no PostgreSQL. Configuration is environment-driven: `DATABASE_URL`,
`BASE_URL`, and `CODE_LENGTH`; Compose reads `POSTGRES_*` from `.env`.

## License

For learning purposes. No license has been chosen yet.
