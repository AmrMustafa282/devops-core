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

## Architecture

```mermaid
flowchart LR
  dev[Developer] -->|push / pull request| gh[GitHub]
  gh --> ci[GitHub Actions CI]
  ci -->|lint, test, build| ghcr[(GHCR image)]
  ci -->|required checks| gh
  dev -->|make tf-apply| tf[Terraform]
  tf -->|kind provider| cluster[Kind cluster<br/>namespace: dev]
  cluster --> app[App<br/>2 replicas]
  cluster --> pg[(Postgres<br/>PVC)]
  cluster --> prom[Prometheus]
  cluster --> graf[Grafana]
  app -->|SQL| pg
  prom -->|scrape /metrics| app
  graf -->|PromQL| prom
  ghcr -.->|image source| app
```

The same code travels the whole loop: `make test` locally, the CI pipeline on
every PR, a SHA-tagged image on `main`, then a Kubernetes rollout. Terraform
owns the cluster; Kustomize owns the workload manifests; Prometheus and Grafana
observe the running pods.

## Roadmap

| Phase | Topic | Status |
| --- | --- | --- |
| 1 | Git workflow | ✅ done |
| 2 | App and tests | ✅ done |
| 3 | Docker | ✅ done |
| 4 | CI pipeline | ✅ done |
| 5 | Infrastructure as Code | ✅ done |
| 6 | Kubernetes and deployment | ✅ done |
| 7 | Monitoring | ✅ done |
| 8 | Wrap-up | ✅ done |

See [docs/PROGRESS.md](docs/PROGRESS.md) for the learning log and
[plan.md](plan.md) for the full brief.

## Concept → phase

| Concept | Phase | Where it lives |
| --- | --- | --- |
| Version control | 1 | protected `main`, feature branches, Conventional Commits |
| Automated testing | 2 | `app/tests/`, pytest, Ruff |
| Containers | 3 | `Dockerfile`, `docker-compose.yml` |
| Continuous Integration | 4 | `.github/workflows/ci.yml`, required checks |
| Infrastructure as Code | 5 | `terraform/` (kind cluster + namespace) |
| Orchestration / CD | 6 | `k8s/` Deployments, Services, probes, rollouts |
| Observability | 7 | `/metrics`, Prometheus rules, Grafana dashboard |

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
├── k8s/                  # app, postgres, Prometheus, Grafana + Kustomize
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

## Full stack from scratch (kind)

This is the end-to-end path used to validate the project: build the venv, run
tests, create the cluster with Terraform, then deploy the app, Postgres,
Prometheus, and Grafana.

Prerequisites: Docker, Python 3.12+, GNU Make, Terraform 1.7+, `kind`, and
`kubectl`. See [Stack](#stack) for versions.

```bash
# 1. application
make install                 # create .venv and install dependencies
make test                    # 8 passed
make lint                    # All checks passed!

# 2. cluster (Terraform -> kind)
make tf-init
make tf-apply                # devops-core node + dev namespace

# 3. workloads (build, load into kind, apply, wait)
cp .env.example .env         # local placeholder values; .env is gitignored
make deploy                  # app, postgres, prometheus, grafana rollouts

kubectl -n dev get deploy,pods,svc,pvc
kubectl -n dev port-forward svc/app 8000:80
curl http://127.0.0.1:8000/health
```

A destructive reset starts over cleanly:

```bash
make tf-destroy              # deletes the kind cluster and its PVC data
docker compose down -v       # deletes the Compose postgres volume, if used
```

Then repeat the steps above. Terraform state is kept in `terraform/` and is
gitignored; `make tf-destroy` is the supported way to remove the cluster.

## API

| Method | Path | Purpose |
| --- | --- | --- |
| `GET` | `/health` | Liveness check, returns `{"status":"ok"}` |
| `GET` | `/ready` | Readiness check including a database round-trip |
| `GET` | `/metrics` | Prometheus metrics (not part of the public API) |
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

## Kubernetes deployment

The `k8s/` overlays deploy Postgres and the app into the Terraform-created `dev`
namespace. Plain YAML plus a small Kustomize overlay sets the image tag; no Helm.

- `app` Deployment: 2 replicas, `/ready` readiness probe, `/health` liveness and
  startup probes, resource requests/limits, `maxUnavailable: 0`, a `preStop`
  grace period, and `minReadySeconds: 10` so endpoints update before old pods
  leave.
- `postgres` Deployment: one replica on a `ReadWriteOnce` PVC, `Recreate`
  strategy, `pg_isready` probes, and a 1Gi volume.
- `app-config` ConfigMap: `BASE_URL`, `CODE_LENGTH`.
- `app-secrets` Secret: created from `.env` by `make deploy`, never committed.
- `app` Service: ClusterIP `80` → container `8000`.
- An init container waits for Postgres before the app starts, so startup no
  longer crash-loops while the database comes up.
- Schema creation takes a PostgreSQL advisory lock, so both replicas can start
  together on an empty database without racing on `CREATE TABLE`.

```bash
make tf-apply              # cluster + dev namespace
make deploy                # build image, load into kind, apply, wait
kubectl -n dev port-forward svc/app 8000:80
curl http://127.0.0.1:8000/health     # {"status":"ok","version":"0.8.0"}
```

Deploy a new version, then roll back:

```bash
make deploy TAG=k8s-v2                 # rolling update, one revision
kubectl -n dev rollout status deployment/app
kubectl -n dev rollout undo deployment/app
kubectl -n dev rollout history deployment/app
```

The acceptance test ran an in-cluster client against the Service during a
rolling update: **532 requests, 0 failures**, with both the old and new versions
observed. `kubectl rollout undo` restored the previous image and version.

## Monitoring

The app exposes Prometheus metrics at `/metrics`:

- `http_requests_total{method,path,status}` — counter, with the route template
  (`/{code}`) as the `path` label so cardinality stays bounded.
- `http_request_duration_seconds{method,path}` — histogram for latency.

Prometheus scrapes the app every 5s (`k8s/03-prometheus.yaml`) and evaluates an
`AppDown` alert:

```promql
up{job="devops-core-app"} == 0   # for 15s
```

Grafana is provisioned with the Prometheus datasource and the `DevOps Core`
dashboard (`uid: devops-core`) showing requests/sec, 5xx error rate, p95
latency, requests by status, and an app-up stat.

```bash
make deploy                               # includes monitoring manifests

kubectl -n dev port-forward svc/prometheus 9090:9090
kubectl -n dev port-forward svc/grafana 3000:3000
# Grafana:    http://127.0.0.1:3000/d/devops-core
# Prometheus: http://127.0.0.1:9090
```

Traffic and alert checks:

```bash
# live dashboard data under traffic
# requests/sec ~8.4, p95 latency ~0.021s, 200/201/404 series present

# stop the app and wait past the 15s `for` window
kubectl -n dev scale deployment/app --replicas=0
curl -s http://127.0.0.1:9090/api/v1/alerts
# AppDown, severity=critical, state=firing

kubectl -n dev scale deployment/app --replicas=2
# the rule returns to inactive after recovery
```

Grafana allows anonymous admin **for this local learning cluster only**; do not
copy that setting to a shared environment.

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
`BASE_URL`, `CODE_LENGTH`, and `APP_VERSION`; Compose reads `POSTGRES_*` from
`.env`.

## License

For learning purposes. No license has been chosen yet.
