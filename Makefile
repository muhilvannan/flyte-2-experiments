# Flyte 2 Local Development Makefile
# ===================================
#
# This Makefile provides commands for setting up and managing Flyte locally
# using either Docker Compose or Kubernetes (Kind)

.PHONY: help install-deps docker-up docker-down docker-logs docker-build \
        kind-create kind-delete kind-deploy kind-status kind-logs \
        clean all test

# Default target
.DEFAULT_GOAL := help

# Variables
FLYTE_VERSION ?= v1.16.3
FLYTE_CONSOLE_VERSION ?= v1.20.1
KIND_CLUSTER_NAME ?= flyte
KUBE_NAMESPACE ?= flyte
DOCKER_REGISTRY ?= localhost:30500

# Colors for output
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[0;33m
RED := \033[0;31m
NC := \033[0m # No Color

# ==============================================================================
# Help
# ==============================================================================

help: ## Show this help message
	@echo ""
	@echo "$(BLUE)Flyte 2 Local Development$(NC)"
	@echo "=========================="
	@echo ""
	@echo "$(GREEN)Docker Compose Commands:$(NC)"
	@grep -E '^docker-[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(YELLOW)%-20s$(NC) %s\n", $$1, $$2}'
	@echo ""
	@echo "$(GREEN)Kubernetes (Kind) Commands:$(NC)"
	@grep -E '^kind-[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(YELLOW)%-20s$(NC) %s\n", $$1, $$2}'
	@echo ""
	@echo "$(GREEN)Other Commands:$(NC)"
	@grep -E '^(install|clean|all|test)[a-zA-Z_-]*:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(YELLOW)%-20s$(NC) %s\n", $$1, $$2}'
	@echo ""

# ==============================================================================
# Prerequisites Installation
# ==============================================================================

install-deps: ## Install required dependencies (Docker, Kind, kubectl, flytectl)
	@echo "$(BLUE)Installing dependencies...$(NC)"
	@./scripts/install-deps.sh

install-flytectl: ## Install flytectl CLI
	@echo "$(BLUE)Installing flytectl...$(NC)"
	@curl -sL https://raw.githubusercontent.com/flyteorg/flyte/master/flytectl/install.sh | bash
	@echo "$(GREEN)flytectl installed to ./bin/flytectl$(NC)"
	@echo "Add to PATH: export PATH=\$$PATH:$$(pwd)/bin"

# ==============================================================================
# Docker Compose Commands
# ==============================================================================

docker-pull: ## Pull all required Docker images
	@echo "$(BLUE)Pulling Flyte Docker images...$(NC)"
	docker pull cr.flyte.org/flyteorg/flyteadmin:$(FLYTE_VERSION)
	docker pull cr.flyte.org/flyteorg/datacatalog:$(FLYTE_VERSION)
	docker pull cr.flyte.org/flyteorg/flyteconsole:$(FLYTE_CONSOLE_VERSION)
	docker pull postgres:15-bookworm
	docker pull minio/minio:latest
	docker pull minio/mc:latest
	@echo "$(GREEN)All images pulled!$(NC)"

docker-up: ## Start Flyte using Docker Compose
	@echo "$(BLUE)Starting Flyte with Docker Compose...$(NC)"
	docker-compose up -d
	@echo ""
	@echo "$(GREEN)Flyte is starting up!$(NC)"
	@echo "  Console:    http://localhost:8080"
	@echo "  Admin API:  http://localhost:8088"
	@echo "  MinIO:      http://localhost:9001 (minio/miniostorage)"
	@echo ""
	@echo "Run 'make docker-logs' to view logs"

docker-down: ## Stop Flyte Docker Compose services
	@echo "$(BLUE)Stopping Flyte...$(NC)"
	docker-compose down

docker-logs: ## View Docker Compose logs
	docker-compose logs -f

docker-logs-admin: ## View FlyteAdmin logs
	docker-compose logs -f flyteadmin

docker-ps: ## Show running containers
	docker-compose ps

docker-clean: ## Remove all Docker Compose resources including volumes
	@echo "$(YELLOW)Removing all Docker Compose resources...$(NC)"
	docker-compose down -v --remove-orphans
	@echo "$(GREEN)Cleaned!$(NC)"

# ==============================================================================
# Kubernetes (Kind) Commands
# ==============================================================================

kind-create: ## Create Kind cluster for Flyte
	@echo "$(BLUE)Creating Kind cluster '$(KIND_CLUSTER_NAME)'...$(NC)"
	@if kind get clusters | grep -q "^$(KIND_CLUSTER_NAME)$$"; then \
		echo "$(YELLOW)Cluster already exists. Use 'make kind-delete' first to recreate.$(NC)"; \
	else \
		kind create cluster --config kubernetes/kind-config.yaml --name $(KIND_CLUSTER_NAME); \
		echo "$(GREEN)Kind cluster created!$(NC)"; \
	fi

kind-delete: ## Delete Kind cluster
	@echo "$(BLUE)Deleting Kind cluster '$(KIND_CLUSTER_NAME)'...$(NC)"
	kind delete cluster --name $(KIND_CLUSTER_NAME)
	@echo "$(GREEN)Cluster deleted!$(NC)"

kind-deploy: ## Deploy Flyte to Kind cluster
	@echo "$(BLUE)Deploying Flyte to Kind cluster...$(NC)"
	kubectl apply -k kubernetes/overlays/local
	@echo ""
	@echo "$(GREEN)Flyte deployed! Waiting for pods...$(NC)"
	@echo "Run 'make kind-status' to check deployment status"

kind-undeploy: ## Remove Flyte from Kind cluster
	@echo "$(BLUE)Removing Flyte from Kind cluster...$(NC)"
	kubectl delete -k kubernetes/overlays/local --ignore-not-found=true

kind-status: ## Show Flyte deployment status in Kind
	@echo "$(BLUE)Flyte Deployment Status:$(NC)"
	@echo ""
	kubectl get pods -n $(KUBE_NAMESPACE) -o wide
	@echo ""
	@echo "$(BLUE)Services:$(NC)"
	kubectl get svc -n $(KUBE_NAMESPACE)

kind-logs: ## View all Flyte logs in Kind
	kubectl logs -n $(KUBE_NAMESPACE) -l app.kubernetes.io/part-of=flyte --all-containers=true -f

kind-logs-admin: ## View FlyteAdmin logs
	kubectl logs -n $(KUBE_NAMESPACE) -l app.kubernetes.io/name=flyteadmin -f

kind-logs-propeller: ## View FlytePropeller logs
	kubectl logs -n $(KUBE_NAMESPACE) -l app.kubernetes.io/name=flytepropeller -f

kind-shell-admin: ## Open shell in FlyteAdmin pod
	kubectl exec -it -n $(KUBE_NAMESPACE) $$(kubectl get pod -n $(KUBE_NAMESPACE) -l app.kubernetes.io/name=flyteadmin -o jsonpath='{.items[0].metadata.name}') -- /bin/sh

kind-port-forward: ## Port forward Flyte services
	@echo "$(BLUE)Port forwarding Flyte services...$(NC)"
	@echo "Console: http://localhost:8080"
	@echo "Admin:   http://localhost:8088"
	@echo ""
	kubectl port-forward -n $(KUBE_NAMESPACE) svc/flyte-console 8080:8080 &
	kubectl port-forward -n $(KUBE_NAMESPACE) svc/flyte-admin 8088:8088 8089:8089 &

kind-kubeconfig: ## Get Kind cluster kubeconfig
	@kind get kubeconfig --name $(KIND_CLUSTER_NAME)

# ==============================================================================
# Build Custom Images
# ==============================================================================

build-admin: ## Build FlyteAdmin image
	@echo "$(BLUE)Building FlyteAdmin image...$(NC)"
	docker build -t flyte-admin:local \
		--build-arg FLYTE_VERSION=$(FLYTE_VERSION) \
		-f docker/flyteadmin/Dockerfile .

build-propeller: ## Build FlytePropeller image
	@echo "$(BLUE)Building FlytePropeller image...$(NC)"
	docker build -t flyte-propeller:local \
		--build-arg FLYTE_VERSION=$(FLYTE_VERSION) \
		-f docker/flytepropeller/Dockerfile .

build-datacatalog: ## Build Datacatalog image
	@echo "$(BLUE)Building Datacatalog image...$(NC)"
	docker build -t flyte-datacatalog:local \
		--build-arg FLYTE_VERSION=$(FLYTE_VERSION) \
		-f docker/datacatalog/Dockerfile .

build-console: ## Build FlyteConsole image
	@echo "$(BLUE)Building FlyteConsole image...$(NC)"
	docker build -t flyte-console:local \
		--build-arg FLYTE_CONSOLE_VERSION=$(FLYTE_CONSOLE_VERSION) \
		-f docker/flyteconsole/Dockerfile docker/flyteconsole/

build-all: build-admin build-propeller build-datacatalog build-console ## Build all custom images
	@echo "$(GREEN)All images built!$(NC)"

# ==============================================================================
# Load Images to Kind
# ==============================================================================

kind-load-images: ## Load custom images into Kind cluster
	@echo "$(BLUE)Loading images into Kind cluster...$(NC)"
	kind load docker-image flyte-admin:local --name $(KIND_CLUSTER_NAME) || true
	kind load docker-image flyte-propeller:local --name $(KIND_CLUSTER_NAME) || true
	kind load docker-image flyte-datacatalog:local --name $(KIND_CLUSTER_NAME) || true
	kind load docker-image flyte-console:local --name $(KIND_CLUSTER_NAME) || true
	@echo "$(GREEN)Images loaded!$(NC)"

# ==============================================================================
# Workflow Commands
# ==============================================================================

register-workflows: ## Register example workflows
	@echo "$(BLUE)Registering workflows...$(NC)"
	@if [ -d "workflows" ]; then \
		pyflyte register --project flytesnacks --domain development workflows/; \
	else \
		echo "$(YELLOW)No workflows directory found$(NC)"; \
	fi

run-hello: ## Run hello world workflow
	@echo "$(BLUE)Running hello world workflow...$(NC)"
	pyflyte run --remote workflows/hello.py hello_world

# ==============================================================================
# Testing & Validation
# ==============================================================================

test: ## Run tests
	@echo "$(BLUE)Running tests...$(NC)"
	@./scripts/test.sh

validate: ## Validate Kubernetes manifests
	@echo "$(BLUE)Validating Kubernetes manifests...$(NC)"
	kubectl kustomize kubernetes/overlays/local | kubectl apply --dry-run=client -f -
	@echo "$(GREEN)Manifests are valid!$(NC)"

# ==============================================================================
# Cleanup
# ==============================================================================

clean: docker-clean ## Clean all resources
	@echo "$(BLUE)Cleaning up...$(NC)"
	@kind delete cluster --name $(KIND_CLUSTER_NAME) 2>/dev/null || true
	@rm -rf bin/
	@echo "$(GREEN)All cleaned up!$(NC)"

# ==============================================================================
# Full Setup
# ==============================================================================

all-docker: docker-pull docker-up ## Pull images and start with Docker Compose
	@echo "$(GREEN)Flyte is running with Docker Compose!$(NC)"

all-kind: kind-create kind-deploy kind-status ## Create Kind cluster and deploy Flyte
	@echo "$(GREEN)Flyte is running on Kind!$(NC)"
	@echo ""
	@echo "Access points:"
	@echo "  Console: http://localhost:30080"
	@echo "  Admin:   http://localhost:30088"
	@echo "  MinIO:   http://localhost:30901"
