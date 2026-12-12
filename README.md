# DevOps Core — URL Shortener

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
| 1 | Git workflow | 🚧 in progress |
| 2 | App and tests | ⬜ planned |
| 3 | Docker | ⬜ planned |
| 4 | CI pipeline | ⬜ planned |
| 5 | Infrastructure as Code | ⬜ planned |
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
├── docker-compose.yml    # app + postgres (Phase 3)
├── .env.example          # documented config, no secrets
├── Makefile              # test / build / up / down
└── README.md
```

## Quickstart

Quickstart commands are added as each phase lands. Until then:

```bash
make help
```

## License

For learning purposes. No license has been chosen yet.
