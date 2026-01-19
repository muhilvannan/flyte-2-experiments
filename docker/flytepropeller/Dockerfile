# FlytePropeller Dockerfile
# Builds the FlytePropeller service from source
#
# FlytePropeller is the data plane component that:
# - Acts as a Kubernetes operator
# - Executes workflow DAGs by launching pods
# - Manages flyteworkflow CRDs
# - Handles task plugin dispatch

ARG FLYTE_VERSION=v1.16.3
ARG GO_VERSION=1.22

# =============================================================================
# Stage 1: Builder - Compile FlytePropeller from source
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

# Build flytepropeller binary
RUN CGO_ENABLED=0 GOOS=linux go build -o /out/flytepropeller ./cmd/single/main.go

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
COPY --from=builder /out/flytepropeller /usr/local/bin/flytepropeller

# Create config directory
RUN mkdir -p /etc/flyte/config && chown -R flyte:flyte /etc/flyte

# Switch to non-root user
USER flyte

WORKDIR /etc/flyte

# Expose ports
# Profiler
EXPOSE 10254

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD curl -f http://localhost:10254/healthcheck || exit 1

ENTRYPOINT ["flytepropeller"]
CMD ["--config", "/etc/flyte/config/flytepropeller.yaml"]
