# DevOps Core — developer entry points.

.DEFAULT_GOAL := help
VENV ?= .venv
PYTHON ?= python

ifeq ($(OS),Windows_NT)
  VENV_PY := $(VENV)/Scripts/python.exe
else
  VENV_PY := $(VENV)/bin/python
endif

.PHONY: help install test lint format build up down clean

help: ## Show available targets
	@echo "DevOps Core — available targets:"
	@echo "  make install  Create .venv and install dependencies"
	@echo "  make test     Run the test suite"
	@echo "  make lint     Run ruff"
	@echo "  make format   Format code with ruff"
	@echo "  make build    Build the container image (Phase 3)"
	@echo "  make up       Start app + postgres locally (Phase 3)"
	@echo "  make down     Stop local stack (Phase 3)"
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

build: ## Placeholder — implemented in Phase 3
	@echo "[phase 3] image build is not wired up yet"

up: ## Placeholder — implemented in Phase 3
	@echo "[phase 3] docker compose up is not wired up yet"

down: ## Placeholder — implemented in Phase 3
	@echo "[phase 3] docker compose down is not wired up yet"

clean: ## Remove caches, the test database, and .venv
	$(VENV_PY) -c "import pathlib, shutil; [shutil.rmtree(p, ignore_errors=True) for p in ('.pytest_cache', '.ruff_cache', 'app/__pycache__', 'app/tests/__pycache__', '$(VENV)')]; [p.unlink(missing_ok=True) for p in (pathlib.Path('.test_shortener.db'), pathlib.Path('shortener.db'))]"
