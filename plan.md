# Agent Execution Plan: DevOps Core Concepts

This version drops the advanced material (GitOps, policy engines, chaos, image signing, multi-env Terraform) and keeps the core loop: **code → test → container → CI → IaC → deploy → monitor.** Paste it into your AI agent as the project brief.

---

## 0. Agent Brief (paste first)

**Goal:** Build a tiny URL shortener and wrap it in the core DevOps lifecycle, so I learn each concept by doing it.

**Stack (kept minimal):**

- App: Python 3.12, FastAPI, PostgreSQL
- Containers: Docker, docker-compose
- CI/CD: GitHub Actions, GHCR
- IaC: Terraform (local kind cluster, no paid cloud)
- Orchestration: Kubernetes manifests (plain YAML, no Helm)
- Monitoring: Prometheus + Grafana

**Rules for the agent:**

1. One phase at a time. Don't continue until the phase's **Acceptance Checks** pass.
2. Explain each concept in 2-3 sentences before implementing it, because my goal is learning.
3. Use a feature branch and PR per phase with conventional commits.
4. Run every verification command and show the output.
5. No hardcoded secrets; use `.env.example`.
6. Everything must run locally and free.
7. If a human action is needed (GitHub settings, tokens), stop and tell me exactly what to do.
8. After each phase, add a short "What I learned / how to verify" note to `docs/PROGRESS.md`.

---

## 1. Repository Layout

```
devops-core/
├── app/
│   ├── main.py
│   ├── tests/
│   ├── requirements.txt
│   └── Dockerfile
├── docker-compose.yml
├── .env.example
├── .github/workflows/ci.yml
├── terraform/          (kind cluster)
├── k8s/                (deployment, service, configmap, secret)
├── monitoring/         (prometheus config, grafana dashboard)
├── docs/PROGRESS.md
├── Makefile
└── README.md
```

---

## 2. Phases

### Phase 1: Git Workflow (Concept: version control and collaboration)

1. Create the repo with `README.md`, `.gitignore`, and a PR template.
2. Document the branching rule: branch, then PR, then merge to `main`.
3. Add a `Makefile` with placeholder targets: `test`, `build`, `up`, `down`.

**Human step:** enable branch protection on `main` (require PR).\
**Acceptance:** PR template shows when opening a PR.

### Phase 2: App and Tests (Concept: automated testing)

1. FastAPI app with:
    - `POST /urls` creates a short link
    - `GET /{code}` redirects
    - `GET /health` returns 200
2. PostgreSQL via SQLAlchemy; config from environment variables.
3. Write 5-6 pytest tests (unit plus API).
4. Add `ruff` for linting.

**Acceptance:** `make test` passes; `ruff check` is clean.

### Phase 3: Docker (Concept: containers)

1. Write a `Dockerfile` (slim base image, non-root user).
2. `docker-compose.yml` running `app` + `postgres` with a volume.
3. Move config into `.env` (with `.env.example` committed).

**Acceptance:** `docker compose up` works; create a short link and follow it with `curl`.

### Phase 4: CI Pipeline (Concept: continuous integration)

`.github/workflows/ci.yml`, on every PR and push to `main`:

1. Lint, then test (with a Postgres service container), then build the Docker image.
2. On `main`, push the image to GHCR tagged with the commit SHA.

**Human step:** make the CI check required on `main`.\
**Acceptance:** a deliberately failing test blocks the PR (show it, then fix it); merge publishes an image.

### Phase 5: Infrastructure as Code (Concept: IaC)

1. Terraform creates a local `kind` Kubernetes cluster (using the kind provider).
2. Create a `dev` namespace through Terraform.

**Acceptance:** `terraform apply` builds the cluster; `terraform destroy` then `apply` rebuilds it identically.

### Phase 6: Kubernetes and Deployment (Concept: orchestration and CD)

1. Write manifests: `Deployment` (2 replicas), `Service`, `ConfigMap`, `Secret`, and a Postgres deployment.
2. Add liveness/readiness probes (`/health`) and resource limits.
3. Add a deploy step to the workflow (or a `make deploy` script) that applies the manifests with the new image tag.
4. Demonstrate a rolling update and a rollback (`kubectl rollout undo`).

**Acceptance:** a code change leads to a new image and then a new pod version with no downtime; rollback works.

### Phase 7: Monitoring (Concept: observability)

1. Expose `/metrics` using `prometheus-client` (request count, latency).
2. Deploy Prometheus and Grafana (simple manifests or one Helm install).
3. Build one Grafana dashboard: requests/sec, error rate, latency.
4. Add one alert rule: app down.

**Acceptance:** the dashboard shows live data under traffic; stopping the app fires the alert.

### Phase 8: Wrap-up

1. README with quickstart, an architecture diagram (Mermaid), and a concept-to-phase map.
2. Test it from scratch: destroy everything, rebuild from the README.

---

## 3. Per-Task Loop for the Agent

```
1. Explain the concept (2-3 sentences)
2. Make the change
3. Run the verification command
4. If it fails: diagnose and fix (max 3 attempts, then report)
5. Commit (conventional message)
6. Update docs/PROGRESS.md
```

## 4. Stop-and-Ask Checkpoints

- After Phase 1 (GitHub settings)
- Before any destructive action (`terraform destroy`, deleting volumes)
- Whenever a real tradeoff needs a decision

## 5. Concept Map

| **Core concept** | **Phase** |
| --- | --- |
| Version control | 1 |
| Automated testing | 2 |
| Containers | 3 |
| Continuous Integration | 4 |
| Infrastructure as Code | 5 |
| Orchestration, Continuous Delivery | 6 |
| Monitoring | 7 |

---

## 6. Add Later (once the core feels comfortable)

GitOps (Argo CD), Helm, secrets management, security scanning (Trivy), autoscaling, load testing, and chaos experiments.
