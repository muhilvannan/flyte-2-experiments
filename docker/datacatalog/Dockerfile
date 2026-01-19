# Datacatalog Dockerfile
# Builds the Datacatalog service from source
#
# Datacatalog is responsible for:
# - Artifact storage and versioning
# - Task output caching
# - Data lineage tracking
# - Memoization of task results

ARG FLYTE_VERSION=v1.16.3
ARG GO_VERSION=1.22

# =============================================================================
# Stage 1: Builder - Compile Datacatalog from source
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

# Build datacatalog binary
RUN CGO_ENABLED=0 GOOS=linux go build -o /out/datacatalog ./cmd/single/main.go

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
COPY --from=builder /out/datacatalog /usr/local/bin/datacatalog

# Create config directory
RUN mkdir -p /etc/flyte/config && chown -R flyte:flyte /etc/flyte

# Switch to non-root user
USER flyte

WORKDIR /etc/flyte

# Expose ports
# gRPC API
EXPOSE 8089
# HTTP API
EXPOSE 8080
# Profiler
EXPOSE 10254

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD curl -f http://localhost:8080/healthcheck || exit 1

ENTRYPOINT ["datacatalog"]
CMD ["serve", "--config", "/etc/flyte/config/datacatalog.yaml"]
