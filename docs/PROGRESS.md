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

---

## Phase 3 — Docker

**Concept.** A container image bundles the app, its Python runtime, and its
dependencies into one immutable artifact, so the exact same bits can run on a
laptop, in CI, and in Kubernetes. Compose describes the multi-container local
environment (API + PostgreSQL), and a named volume keeps database files outside
the container lifecycle.

**What was built**

- `Dockerfile` on `python:3.12-slim`, dependencies installed in their own layer,
  running as unprivileged `app` (uid/gid 10001), with a `/health` healthcheck.
- `.dockerignore` to keep `.git`, `.venv`, tests, docs, and `.env` out of the
  build context.
- `docker-compose.yml`: `app` + `postgres:16-alpine`, a `pg_isready` healthcheck,
  `depends_on: condition: service_healthy`, and the `postgres_data` volume.
- `.env.example` documents `POSTGRES_*`, `BASE_URL`, and `CODE_LENGTH`; the real
  `.env` is gitignored.
- `make build`, `make up` (`--wait`), `make down`, `make logs`, `make ps`.

**What I learned**

- Copying `requirements.txt` and installing before copying the source lets
  Docker reuse the dependency layer when only application code changes.
- Containers should not run as root; `USER app` plus a healthcheck are baseline
  production hygiene.
- `depends_on` alone only waits for the container to start; the healthcheck
  condition waits until PostgreSQL actually accepts connections.
- A named volume survives `docker compose down`; only `down -v` (destructive)
  deletes the data.
- On this Windows/Docker setup, `localhost` resolved to IPv6 `::1` and the
  published port accepted the connection but never answered. Binding
  `127.0.0.1:8000:8000` and documenting `127.0.0.1` avoids that trap.

**How to verify**

```bash
cp .env.example .env
make up
make ps                                  # both services healthy
docker compose exec -T app id            # uid=10001(app)
curl -s http://127.0.0.1:8000/health     # {"status":"ok"}

curl -s -X POST http://127.0.0.1:8000/urls \
  -H "Content-Type: application/json" \
  -d '{"url":"https://example.com/from-compose"}'
# {"code":"2V4fxs8","short_url":"http://127.0.0.1:8000/2V4fxs8",...}
curl -i http://127.0.0.1:8000/2V4fxs8     # 307 -> https://example.com/from-compose
```

Restart persistence:

```bash
make down
make up
curl -i http://127.0.0.1:8000/<same-code>   # still 307
```

**Status:** ✅ done. Phase 3 PR:
<https://github.com/AmrMustafa282/devops-core/pull/3>.

---

## Phase 4 — Continuous Integration

**Concept.** CI runs the same lint, tests, and image build for every proposed
change, on a clean machine, so results do not depend on the developer's laptop.
Branch protection turns those job results into a gate: `main` cannot receive a
red change. A push to `main` also publishes an immutable image tagged with the
commit SHA, giving every deployment an exact, traceable artifact.

**What was built**

- `.github/workflows/ci.yml` with three jobs: `Lint`, `Test`, `Build image`.
- `Test` runs against a `postgres:16-alpine` service container and prints the
  SQLAlchemy dialect to prove it is `postgresql`.
- `Build image` builds the Docker image on PRs without pushing.
- On `main`, the build job pushes `ghcr.io/amrmustafa282/devops-core:<sha>` and
  `:latest` using the workflow-scoped `GITHUB_TOKEN`.
- `Lint` and `Test` are required status checks on `main` (strict: branch must be
  up to date before merging).
- Tests now honor an injected `DATABASE_URL`; SQLite remains the local fallback.
- Added pytest `pythonpath = ["."]` so bare `pytest` also resolves the app.

**What I learned**

- A bare `pytest` invocation does not add the repository root to `sys.path`;
  `python -m pytest` does. The `pythonpath` pytest setting makes both work.
- CI must test against the real database engine; SQLite-only tests can hide
  PostgreSQL behavior. The service container + `DATABASE_URL` closes that gap.
- Required checks are branch-protection settings, not workflow files. They must
  be enabled after the check names exist.
- A failing `Lint` or `Test` blocks the PR, and `Build image` is skipped because
  it `needs` both jobs. The PR reported `mergeStateStatus: BLOCKED`.
- GHCR requires a lowercase image path; bash's `${GITHUB_REPOSITORY_OWNER,,}`
  handles that.

**How to verify**

Locally:

```bash
make test    # 6 passed
make lint    # All checks passed!
```

On GitHub:

1. PR #4 shows green `Lint`, `Test`, and `Build image` checks.
2. The deliberately failing run:
   <https://github.com/AmrMustafa282/devops-core/actions/runs/48908575138>
   showed `Test fail` and `mergeStateStatus: BLOCKED`.
3. Removing the failing test returned the PR to `CLEAN`.
4. Settings → Branches → `main` lists `Lint` and `Test` as required.
5. After merging, the `main` run pushes the SHA-tagged image to GHCR.

**Status:** ✅ done. Phase 4 PR:
<https://github.com/AmrMustafa282/devops-core/pull/4>.

---

## Phase 5 — Infrastructure as Code

**Concept.** IaC keeps the desired infrastructure in versioned files instead of
in someone's memory or a runbook. Terraform diffs that desired state against its
recorded state and applies only what changed, so the same code creates,
rebuilds, or destroys the environment identically.

**What was built**

- `terraform/versions.tf` — Terraform `>= 1.7`, `tehcyx/kind ~> 0.13`.
- `terraform/variables.tf` — cluster name, node image (`kindest/node:v1.34.8`),
  namespace, and kubeconfig path.
- `terraform/main.tf` — `kind_cluster.this` plus a `terraform_data` resource that
  creates the `dev` namespace idempotently via `kubectl ... | kubectl apply -f -`.
- `terraform/outputs.tf` — cluster name, kubectl context, kubeconfig path, and
  namespace.
- Make targets: `tf-init`, `tf-plan`, `tf-apply`, `tf-destroy`, `tf-output`.
- `.gitignore` already covered `.terraform/`, `*.tfstate*`, and `*.tfplan`.

**What I learned**

- The kind provider writes its kubeconfig during apply, so provider configuration
  for a downstream Kubernetes provider would be unknown at plan time. Running
  `kubectl` from a `local-exec` provisioner avoids that cycle.
- `cmd.exe` strips/mangles quoted arguments; passing `KUBECONFIG` through the
  provisioner's `environment` map is more portable than `--kubeconfig "..."`.
- Terraform keeps state even for local clusters. `.terraform.lock.hcl` is
  committed so provider versions are reproducible; state is not.
- `terraform_data` gives a dependency-aware hook for imperative steps (here,
  namespace creation) while keeping ordering through `triggers_replace`.
- A `destroy`/`apply` pair is the honest test that the code is the source of
  truth, not the surviving cluster.

**How to verify**

```bash
make tf-init
make tf-plan      # 2 to add on a clean slate
make tf-apply

kubectl --kubeconfig ~/.kube/devops-core-config get nodes
# devops-core-control-plane   Ready   control-plane   v1.34.8
kubectl --kubeconfig ~/.kube/devops-core-config get namespace dev
# dev   Active

make tf-destroy   # kind get clusters -> "No kind clusters found."
make tf-apply     # same cluster + namespace recreated
```

**Status:** ✅ done. Phase 5 PR:
<https://github.com/AmrMustafa282/devops-core/pull/5>.

---

## Phase 6 — Kubernetes and Deployment

**Concept.** Kubernetes reconciles declared resources: a Deployment keeps the
requested replica count and replaces pods safely. Readiness probes keep traffic
away from pods that cannot serve, and a rolling update replaces pods gradually,
so a new image arrives without an outage. ReplicaSet history makes `rollout
undo` a one-command rollback.

**What was built**

- `k8s/00-configmap.yaml` — `BASE_URL`, `CODE_LENGTH`.
- `k8s/01-postgres.yaml` — `postgres:16-alpine` Deployment on a 1Gi PVC,
  `Recreate` strategy, `pg_isready` probes, Service `postgres:5432`.
- `k8s/02-app.yaml` — app Deployment (2 replicas), ClusterIP Service `80`→`8000`,
  init container waiting for Postgres, `/ready` readiness, `/health` liveness
  and startup probes, CPU/memory requests and limits, `maxUnavailable: 0`,
  `preStop` sleep, and `minReadySeconds: 10`.
- `k8s/kustomization.yaml` — sets the image tag; `make deploy TAG=...` renders a
  copy to `.k8s-build/` and applies it, so each deploy is one revision.
- `make deploy` — builds the image, loads it into kind, creates/updates the
  `app-secrets` Secret from `.env`, applies the overlay, waits for both rollouts.
- `app/config.py` — `APP_VERSION` setting surfaced by `/health` and `/ready`.
- `app/main.py` — `/ready` performs `SELECT 1` so readiness reflects the
  database, while `/health` stays a pure liveness check.
- Tests: `/health` now asserts the version field; added `/ready` coverage.

**What I learned**

- Without an init container, the app's `create_all` ran before Postgres was
  reachable and the process exited; Kubernetes restarted it, but readiness and
  startup were noisy. Waiting for `pg_isready` is deterministic.
- A liveness probe should not depend on a downstream service, or a database
  blip will restart every app pod. Readiness is the right place for that check.
- `maxUnavailable: 0` keeps the desired replicas during the rollout, but
  endpoint propagation still matters. A `preStop` sleep plus `minReadySeconds`
  removed the last connection failures (532 requests, 0 failures).
- `kubectl apply` of a manifest with a fixed image tag, followed by
  `kubectl set image`, creates two revisions. Rendering the tag with Kustomize
  before apply keeps one revision and makes `rollout undo` predictable.
- Secrets should be created from local values at deploy time, not committed;
  `make deploy` derives `app-secrets` from `.env`.
- `kubectl port-forward svc/app` binds to one pod, so it dies when that pod is
  replaced. An in-cluster traffic client is the correct way to measure downtime.

**How to verify**

```bash
make tf-apply
make deploy

kubectl -n dev get deploy,pods,svc,pvc
kubectl -n dev port-forward svc/app 8000:80
curl http://127.0.0.1:8000/health   # {"status":"ok","version":"0.6.0"}
curl http://127.0.0.1:8000/ready    # {"status":"ready","version":"0.6.0"}

# rolling update + traffic test (in-cluster client)
make deploy TAG=k8s-v6
# RESULT ok=532 fail=0 v5_or_earlier=260 v6=272

# rollback
kubectl -n dev rollout undo deployment/app
kubectl -n dev get pods -l app.kubernetes.io/name=app
# image returns to devops-core-app:k8s-v5, /health reports 0.5.0
```

**Status:** ✅ done. Phase 6 PR:
<https://github.com/AmrMustafa282/devops-core/pull/6>.

---

## Phase 7 — Monitoring

**Concept.** Metrics are cheap numeric time series: counters for how many
requests happened, histograms for how long they took. Prometheus scrapes those
series, Grafana queries them into a dashboard, and alert rules turn a condition
such as "the app is unreachable" into a firing alert instead of a surprise.

**What was built**

- `app/metrics.py` — `http_requests_total{method,path,status}` counter and
  `http_request_duration_seconds` histogram, plus an ASGI middleware and the
  `/metrics` endpoint. `/metrics` itself is excluded from the counters.
- Route templates (`/{code}`) are used for the `path` label, not raw URLs.
- `k8s/03-prometheus.yaml` — Prometheus scraping `app.dev.svc.cluster.local:80`
  every 5s, with the `AppDown` alert (`up{job="devops-core-app"} == 0`, `for:
  15s`) and a Service.
- `k8s/04-grafana.yaml` — Grafana with a provisioned Prometheus datasource and
  the `DevOps Core` dashboard: requests/sec, 5xx error rate, p95 latency,
  requests by status, app-up stat.
- `make deploy` now creates the Grafana admin password in `app-secrets` and
  waits for the Prometheus and Grafana rollouts.
- Tests cover `/metrics` label output (8 tests total).

**What I learned**

- An absent numerator makes a ratio query return "no data", not `0`. Wrapping it
  in `... or vector(0)` is what makes an error-rate panel read `0%` when there
  are no errors.
- Alert state is `inactive → pending → firing`. A 15s `for` means the alert is
  still pending at exactly 15s; waiting one more evaluation interval matters.
- Scrape interval and rule evaluation interval both matter: `up` flips only
  after a scrape timeout, then the `for` window starts.
- Label cardinality is a design decision. Using the route template keeps one
  series per endpoint instead of one per short code.
- Grafana provisioning via ConfigMaps (datasource + dashboard provider + JSON)
  makes the dashboard reproducible; anonymous admin is only acceptable locally.
- A pod-scaled-to-zero is a clean way to test an "app down" alert without
  deleting data.

**How to verify**

```bash
make deploy TAG=k8s-v7

kubectl -n dev port-forward svc/prometheus 9090:9090
kubectl -n dev port-forward svc/grafana 3000:3000
# dashboard: http://127.0.0.1:3000/d/devops-core

# Prometheus saw the app
curl -s http://127.0.0.1:9090/api/v1/targets
# health: up, scrapeUrl: .../metrics

# live data under traffic
# sum(rate(http_requests_total[1m]))              => 8.3569
# histogram_quantile(0.95, ...)                   => 0.0211
# sum by (status) (...)                           => 200, 201, 404
# max(up{job="devops-core-app"})                  => 1

# alert
kubectl -n dev scale deployment/app --replicas=0
# /api/v1/alerts -> AppDown, severity=critical, state=firing
kubectl -n dev scale deployment/app --replicas=2
# rule returns to inactive
```

**Status:** ✅ done. Phase 7 PR:
<https://github.com/AmrMustafa282/devops-core/pull/7>.

---

## Phase 8 — Wrap-up

**Concept.** A README is an executable runbook: if a new machine can rebuild the
whole system from it, the project is reproducible. Doing that rebuild from zero
is also the harshest test, because it exercises ordering and first-start
behavior that a long-running environment hides.

**What was built**

- Mermaid architecture diagram in the README: code → CI → image, Terraform →
  kind, app + Postgres + Prometheus + Grafana.
- Concept-to-phase table mapping every core concept to the files that implement
  it.
- A "Full stack from scratch (kind)" quickstart with prerequisites, ordered
  commands, health checks, and the destructive reset path.
- Corrected the repository layout (monitoring lives in `k8s/`, not a separate
  `monitoring/` directory).
- Fixed a real first-start race found by the rebuild: both app replicas called
  `Base.metadata.create_all` on an empty PostgreSQL database, and one crashed
  with `duplicate key value violates unique constraint "pg_type_typname_nsp_index"`.
  Schema creation now takes a transaction-scoped `pg_advisory_xact_lock`, so the
  second replica waits and finds the tables already created.
- Version bumped to `0.8.0`.

**What I learned**

- A from-scratch rebuild is not ceremony: it exposed a concurrency bug that
  never appeared on the existing database.
- `create_all` is not migration-safe under concurrency. A transaction-scoped
  advisory lock is a small, dependency-free way to serialize startup; a real
  service would move to Alembic and migrations.
- `make tf-destroy` intentionally prompts for confirmation. Non-interactive
  automation needs `terraform destroy -auto-approve` (or `TF_CLI_ARGS_apply`
  for apply).
- Recreating the venv verified the requirements from a clean slate rather than
  a warmed cache.
- Documentation drifts: the layout still listed a `monitoring/` directory that
  never existed. The rebuild path is where that gets caught.
- The rebuilt stack came up with all four Deployments ready, the app served and
  redirected a live link, Prometheus scraped it, and Grafana loaded the
  5-panel dashboard.

**How to verify**

```bash
# destructive reset (approved for this test)
make tf-destroy                      # confirm "yes"
docker compose down -v

kind get clusters                    # No kind clusters found.
docker volume ls --filter name=devops-core   # no volume

# rebuild from the README
make install                         # clean .venv
make test                            # 8 passed
make lint                            # All checks passed!
make tf-init
TF_CLI_ARGS_apply=-auto-approve make tf-apply   # 2 added
make deploy                          # app, postgres, prometheus, grafana

kubectl -n dev get deploy,pods,svc,pvc
curl http://127.0.0.1:8000/health    # {"status":"ok","version":"0.8.0"}
curl -s -X POST http://127.0.0.1:8000/urls \
  -H "Content-Type: application/json" \
  -d '{"url":"https://example.com/rebuild"}'
# 307 redirect to the target URL

# fresh-database race check
kubectl -n dev exec deploy/postgres -- psql -U shortener -d shortener \
  -c "DROP TABLE short_urls"
kubectl -n dev rollout restart deployment/app
kubectl -n dev rollout status deployment/app
# both new pods: RESTARTS 0, short_urls recreated

# monitoring after the rebuild
# Prometheus target: up
# sum(rate(http_requests_total[1m])) => 0.56
# Grafana: DevOps Core, 5 panels
```

Metric samples after the rebuild:

```text
http_requests_total{method="GET",path="/health",status="200"} 9.0
http_requests_total{method="POST",path="/urls",status="201"} 1.0
http_requests_total{method="GET",path="/{code}",status="307"} 1.0
```

**Status:** ✅ done. Phase 8 PR:
<https://github.com/AmrMustafa282/devops-core/pull/8>.



