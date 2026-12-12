# DevOps Core — developer entry points.

.DEFAULT_GOAL := help
VENV ?= .venv
PYTHON ?= python

# Local deployment defaults (override on the command line, e.g. TAG=k8s-v2).
-include .env

NAMESPACE ?= dev
CLUSTER ?= devops-core
IMAGE ?= devops-core-app
TAG ?= k8s-v1
K8S_DIR ?= k8s
K8S_BUILD ?= .k8s-build

ifeq ($(OS),Windows_NT)
  VENV_PY := $(VENV)/Scripts/python.exe
  KUBECONFIG ?= $(USERPROFILE)/.kube/devops-core-config
else
  VENV_PY := $(VENV)/bin/python
  KUBECONFIG ?= $(HOME)/.kube/devops-core-config
endif

POSTGRES_USER ?= shortener
POSTGRES_DB ?= shortener
POSTGRES_PASSWORD ?= change-me-in-local-env
GRAFANA_ADMIN_PASSWORD ?= $(POSTGRES_PASSWORD)

export KUBECONFIG

.PHONY: help install test lint format build up down logs ps clean tf-init tf-plan tf-apply tf-destroy tf-output k8s-image k8s-secret k8s-render k8s-apply deploy

help: ## Show available targets
	@echo "DevOps Core — available targets:"
	@echo "  make install  Create .venv and install dependencies"
	@echo "  make test     Run the test suite"
	@echo "  make lint     Run ruff"
	@echo "  make format   Format code with ruff"
	@echo "  make build    Build the app image"
	@echo "  make up       Build and start app + postgres, wait until healthy"
	@echo "  make down     Stop the local stack (keeps the database volume)"
	@echo "  make logs     Follow app logs"
	@echo "  make ps       Show container status"
	@echo "  make tf-init  Install Terraform providers for the kind cluster"
	@echo "  make tf-plan  Show the planned infrastructure changes"
	@echo "  make tf-apply Create/update the kind cluster and dev namespace"
	@echo "  make tf-destroy Delete the kind cluster (destructive)"
	@echo "  make tf-output Show Terraform outputs"
	@echo "  make k8s-image Build the app image and load it into kind"
	@echo "  make k8s-secret Create/update the app database Secret"
	@echo "  make deploy   Build, load, apply manifests, wait for rollout"
	@echo "  make clean    Remove local caches and test database"

install: ## Create the virtualenv and install runtime + dev dependencies
	$(PYTHON) -m venv $(VENV)
	$(VENV_PY) -m pip install --upgrade pip
	$(VENV_PY) -m pip install -r app/requirements-dev.txt

test: ## Run pytest
	$(VENV_PY) -m pytest

lint: ## Lint the application and tests
	$(VENV_PY) -m ruff check app

format: ## Format the application and tests
	$(VENV_PY) -m ruff format app

build: ## Build the app image
	docker compose build

up: ## Build and start app + postgres, then wait for health
	docker compose up -d --build --wait

down: ## Stop the stack, keeping the postgres volume
	docker compose down

logs: ## Follow app logs
	docker compose logs -f app

ps: ## Show container status
	docker compose ps

tf-init: ## Download Terraform providers
	terraform -chdir=terraform init -input=false

tf-plan: ## Preview infrastructure changes
	terraform -chdir=terraform plan -input=false

tf-apply: ## Create/update the kind cluster and dev namespace
	terraform -chdir=terraform apply -input=false

tf-destroy: ## Delete the kind cluster (destructive)
	terraform -chdir=terraform destroy -input=false

tf-output: ## Print Terraform outputs
	terraform -chdir=terraform output

k8s-image: ## Build the app image and load it into the kind cluster
	docker build -t $(IMAGE):$(TAG) .
	kind load docker-image $(IMAGE):$(TAG) --name $(CLUSTER)

k8s-secret: ## Create/update the app Secret from local env values
	kubectl -n $(NAMESPACE) create secret generic app-secrets --from-literal=POSTGRES_PASSWORD="$(POSTGRES_PASSWORD)" --from-literal=GRAFANA_ADMIN_PASSWORD="$(GRAFANA_ADMIN_PASSWORD)" --from-literal=DATABASE_URL="postgresql+psycopg://$(POSTGRES_USER):$(POSTGRES_PASSWORD)@postgres:5432/$(POSTGRES_DB)" --dry-run=client -o yaml | kubectl apply -f -

k8s-render: ## Render manifests with the requested image tag
	$(VENV_PY) -c "import pathlib, shutil; src = pathlib.Path('$(K8S_DIR)'); out = pathlib.Path('$(K8S_BUILD)'); shutil.rmtree(out, ignore_errors=True); shutil.copytree(src, out); p = out / 'kustomization.yaml'; p.write_text(p.read_text().replace('newTag: k8s-v1', 'newTag: $(TAG)'))"

k8s-apply: k8s-image k8s-secret k8s-render ## Apply manifests and wait for the rollout
	kubectl apply -k $(K8S_BUILD)
	kubectl -n $(NAMESPACE) rollout status deployment/postgres --timeout=180s
	kubectl -n $(NAMESPACE) rollout status deployment/app --timeout=180s
	kubectl -n $(NAMESPACE) rollout status deployment/prometheus --timeout=180s
	kubectl -n $(NAMESPACE) rollout status deployment/grafana --timeout=180s

deploy: k8s-apply ## Build, load, apply, and roll out the app

clean: ## Remove caches, the test database, and .venv
	$(VENV_PY) -c "import pathlib, shutil; [shutil.rmtree(p, ignore_errors=True) for p in ('.pytest_cache', '.ruff_cache', 'app/__pycache__', 'app/tests/__pycache__', '$(VENV)')]; [p.unlink(missing_ok=True) for p in (pathlib.Path('.test_shortener.db'), pathlib.Path('shortener.db'))]"
