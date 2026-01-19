#!/bin/bash
# Kind Cluster Setup Script for Flyte
# ====================================
# Creates a Kind cluster and deploys Flyte

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

CLUSTER_NAME="${CLUSTER_NAME:-flyte}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo -e "${BLUE}Flyte Kind Cluster Setup${NC}"
echo "========================"
echo ""

# Check prerequisites
check_prereqs() {
    echo -e "${BLUE}Checking prerequisites...${NC}"

    if ! command -v docker &> /dev/null; then
        echo -e "${RED}Docker is not installed. Please install Docker first.${NC}"
        exit 1
    fi

    if ! docker info &> /dev/null; then
        echo -e "${RED}Docker is not running. Please start Docker.${NC}"
        exit 1
    fi

    if ! command -v kind &> /dev/null; then
        echo -e "${RED}Kind is not installed. Run 'make install-deps' first.${NC}"
        exit 1
    fi

    if ! command -v kubectl &> /dev/null; then
        echo -e "${RED}kubectl is not installed. Run 'make install-deps' first.${NC}"
        exit 1
    fi

    echo -e "${GREEN}All prerequisites met!${NC}"
    echo ""
}

# Create Kind cluster
create_cluster() {
    echo -e "${BLUE}Creating Kind cluster '${CLUSTER_NAME}'...${NC}"

    if kind get clusters 2>/dev/null | grep -q "^${CLUSTER_NAME}$"; then
        echo -e "${YELLOW}Cluster '${CLUSTER_NAME}' already exists.${NC}"
        read -p "Delete and recreate? (y/N) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            kind delete cluster --name "$CLUSTER_NAME"
        else
            echo "Using existing cluster."
            return
        fi
    fi

    kind create cluster --config "${PROJECT_DIR}/kubernetes/kind-config.yaml" --name "$CLUSTER_NAME"

    echo -e "${GREEN}Cluster created!${NC}"
    echo ""
}

# Wait for cluster to be ready
wait_for_cluster() {
    echo -e "${BLUE}Waiting for cluster to be ready...${NC}"

    kubectl wait --for=condition=Ready nodes --all --timeout=120s

    echo -e "${GREEN}Cluster is ready!${NC}"
    echo ""
}

# Deploy Flyte
deploy_flyte() {
    echo -e "${BLUE}Deploying Flyte...${NC}"

    # Apply Kustomize configuration
    kubectl apply -k "${PROJECT_DIR}/kubernetes/overlays/local"

    echo ""
    echo -e "${BLUE}Waiting for Flyte pods to be ready...${NC}"

    # Wait for deployments
    echo "Waiting for PostgreSQL..."
    kubectl wait --for=condition=Available deployment/flyte-postgres -n flyte --timeout=180s || true

    echo "Waiting for MinIO..."
    kubectl wait --for=condition=Available deployment/flyte-minio -n flyte --timeout=180s || true

    echo "Waiting for FlyteAdmin..."
    kubectl wait --for=condition=Available deployment/flyte-admin -n flyte --timeout=300s || true

    echo "Waiting for Datacatalog..."
    kubectl wait --for=condition=Available deployment/flyte-datacatalog -n flyte --timeout=300s || true

    echo "Waiting for FlytePropeller..."
    kubectl wait --for=condition=Available deployment/flyte-propeller -n flyte --timeout=300s || true

    echo "Waiting for FlyteConsole..."
    kubectl wait --for=condition=Available deployment/flyte-console -n flyte --timeout=180s || true

    echo -e "${GREEN}Flyte deployed!${NC}"
    echo ""
}

# Print status
print_status() {
    echo -e "${BLUE}Flyte Deployment Status:${NC}"
    echo ""
    kubectl get pods -n flyte
    echo ""
    kubectl get svc -n flyte
    echo ""
}

# Print access info
print_access_info() {
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}Flyte is ready!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo "Access Points:"
    echo "  Flyte Console:  http://localhost:30080"
    echo "  FlyteAdmin API: http://localhost:30088"
    echo "  MinIO Console:  http://localhost:30901"
    echo "  MinIO API:      http://localhost:30900"
    echo "  PostgreSQL:     localhost:30432"
    echo ""
    echo "MinIO Credentials:"
    echo "  Username: minio"
    echo "  Password: miniostorage"
    echo ""
    echo "Useful Commands:"
    echo "  kubectl get pods -n flyte        # Check pod status"
    echo "  kubectl logs -n flyte -l app.kubernetes.io/name=flyteadmin -f  # View admin logs"
    echo "  make kind-status                 # Quick status check"
    echo ""
}

# Main
main() {
    check_prereqs
    create_cluster
    wait_for_cluster
    deploy_flyte
    print_status
    print_access_info
}

main "$@"
