# DevOps Core — developer entry points.
# Targets are filled in as the matching phase lands.

.DEFAULT_GOAL := help

.PHONY: help test build up down clean

help: ## Show available targets
	@echo "DevOps Core — available targets:"
	@echo "  make test   Run the test suite (Phase 2)"
	@echo "  make build  Build the container image (Phase 3)"
	@echo "  make up     Start app + postgres locally (Phase 3)"
	@echo "  make down   Stop local stack (Phase 3)"
	@echo "  make clean  Remove local build artifacts"

test: ## Placeholder — implemented in Phase 2
	@echo "[phase 2] tests are not wired up yet"

build: ## Placeholder — implemented in Phase 3
	@echo "[phase 3] image build is not wired up yet"

up: ## Placeholder — implemented in Phase 3
	@echo "[phase 3] docker compose up is not wired up yet"

down: ## Placeholder — implemented in Phase 3
	@echo "[phase 3] docker compose down is not wired up yet"

clean: ## Remove local build artifacts
	@rm -rf .pytest_cache .ruff_cache __pycache__ app/__pycache__ app/tests/__pycache__ 2>/dev/null || true
