# FlyteAdmin Dockerfile
# Builds the FlyteAdmin service from source
#
# FlyteAdmin is the control plane component that handles:
# - REST/gRPC API for workflow management
# - Task and workflow registration
# - Execution tracking and scheduling
# - Database operations (PostgreSQL)

ARG FLYTE_VERSION=v1.16.3
ARG GO_VERSION=1.22

# =============================================================================
# Stage 1: Builder - Compile FlyteAdmin from source
# =============================================================================
FROM golang:${GO_VERSION}-bullseye AS builder

ARG FLYTE_VERSION

WORKDIR /build

# Install build dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    make \
    && rm -rf /var/lib/apt/lists/*

# Clone Flyte repository
RUN git clone --depth 1 --branch ${FLYTE_VERSION} https://github.com/flyteorg/flyte.git

WORKDIR /build/flyte

# Download Go modules
RUN go mod download

# Build flyteadmin binary
RUN CGO_ENABLED=0 GOOS=linux go build -o /out/flyteadmin ./cmd/single/main.go

# =============================================================================
# Stage 2: Runtime - Minimal production image
# =============================================================================
FROM debian:bullseye-slim AS runtime

# Install runtime dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user
RUN groupadd -r flyte && useradd -r -g flyte flyte

# Copy binary from builder
COPY --from=builder /out/flyteadmin /usr/local/bin/flyteadmin

# Create config directory
RUN mkdir -p /etc/flyte/config && chown -R flyte:flyte /etc/flyte

# Switch to non-root user
USER flyte

WORKDIR /etc/flyte

# Expose ports
# HTTP API
EXPOSE 8088
# gRPC API
EXPOSE 8089
# Profiler
EXPOSE 10254

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD curl -f http://localhost:8088/healthcheck || exit 1

ENTRYPOINT ["flyteadmin"]
CMD ["serve", "--config", "/etc/flyte/config/flyteadmin.yaml"]
