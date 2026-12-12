# DevOps Core — developer entry points.

.DEFAULT_GOAL := help
VENV ?= .venv
PYTHON ?= python

ifeq ($(OS),Windows_NT)
  VENV_PY := $(VENV)/Scripts/python.exe
else
  VENV_PY := $(VENV)/bin/python
endif

.PHONY: help install test lint format build up down logs ps clean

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

clean: ## Remove caches, the test database, and .venv
	$(VENV_PY) -c "import pathlib, shutil; [shutil.rmtree(p, ignore_errors=True) for p in ('.pytest_cache', '.ruff_cache', 'app/__pycache__', 'app/tests/__pycache__', '$(VENV)')]; [p.unlink(missing_ok=True) for p in (pathlib.Path('.test_shortener.db'), pathlib.Path('shortener.db'))]"
