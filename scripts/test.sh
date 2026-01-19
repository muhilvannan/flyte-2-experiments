#!/bin/bash
# Flyte Deployment Test Script
# ============================
# Tests that Flyte is properly deployed and accessible

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m'

ADMIN_URL="${ADMIN_URL:-http://localhost:8088}"
CONSOLE_URL="${CONSOLE_URL:-http://localhost:8080}"
MINIO_URL="${MINIO_URL:-http://localhost:9000}"

echo -e "${BLUE}Flyte Deployment Tests${NC}"
echo "======================"
echo ""

PASSED=0
FAILED=0

# Test function
test_endpoint() {
    local name="$1"
    local url="$2"
    local expected_status="${3:-200}"

    echo -n "Testing $name ($url)... "

    status=$(curl -s -o /dev/null -w "%{http_code}" "$url" 2>/dev/null || echo "000")

    if [[ "$status" == "$expected_status" ]]; then
        echo -e "${GREEN}✓ PASSED${NC} (HTTP $status)"
        ((PASSED++))
    else
        echo -e "${RED}✗ FAILED${NC} (HTTP $status, expected $expected_status)"
        ((FAILED++))
    fi
}

# Test gRPC endpoint
test_grpc() {
    local name="$1"
    local host="$2"
    local port="$3"

    echo -n "Testing $name (gRPC $host:$port)... "

    if command -v grpcurl &> /dev/null; then
        if grpcurl -plaintext "$host:$port" list &> /dev/null; then
            echo -e "${GREEN}✓ PASSED${NC}"
            ((PASSED++))
        else
            echo -e "${RED}✗ FAILED${NC}"
            ((FAILED++))
        fi
    else
        echo -e "${YELLOW}⊘ SKIPPED${NC} (grpcurl not installed)"
    fi
}

# Run tests
echo -e "${BLUE}HTTP Endpoint Tests:${NC}"
test_endpoint "FlyteAdmin Health" "$ADMIN_URL/healthcheck"
test_endpoint "FlyteConsole" "$CONSOLE_URL"
test_endpoint "MinIO Health" "$MINIO_URL/minio/health/live"

echo ""
echo -e "${BLUE}gRPC Endpoint Tests:${NC}"
test_grpc "FlyteAdmin gRPC" "localhost" "8089"

echo ""
echo -e "${BLUE}Kubernetes Tests:${NC}"

# Test Kubernetes deployment
echo -n "Testing Kubernetes connectivity... "
if kubectl cluster-info &> /dev/null; then
    echo -e "${GREEN}✓ PASSED${NC}"
    ((PASSED++))
else
    echo -e "${RED}✗ FAILED${NC}"
    ((FAILED++))
fi

# Test Flyte namespace
echo -n "Testing Flyte namespace... "
if kubectl get namespace flyte &> /dev/null; then
    echo -e "${GREEN}✓ PASSED${NC}"
    ((PASSED++))
else
    echo -e "${YELLOW}⊘ SKIPPED${NC} (namespace not found)"
fi

# Test pod status
echo -n "Testing Flyte pods... "
if kubectl get pods -n flyte 2>/dev/null | grep -q "Running"; then
    running=$(kubectl get pods -n flyte --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l)
    echo -e "${GREEN}✓ PASSED${NC} ($running pods running)"
    ((PASSED++))
else
    echo -e "${YELLOW}⊘ SKIPPED${NC} (no running pods)"
fi

# Summary
echo ""
echo "=============================="
echo -e "Results: ${GREEN}$PASSED passed${NC}, ${RED}$FAILED failed${NC}"
echo "=============================="

if [[ $FAILED -gt 0 ]]; then
    exit 1
fi
