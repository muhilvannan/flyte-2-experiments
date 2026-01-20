# FlyteCopilot Dockerfile
# Builds the FlyteCopilot sidecar from source
#
# FlyteCopilot is a sidecar container that:
# - Handles data movement for tasks
# - Downloads inputs from object storage
# - Uploads outputs to object storage
# - Manages raw data references

ARG FLYTE_VERSION=v1.16.3
ARG GO_VERSION=1.24

# =============================================================================
# Stage 1: Builder - Compile FlyteCopilot from source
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

# Build flytecopilot binary
RUN CGO_ENABLED=0 GOOS=linux go build -o /out/flytecopilot ./cmd/single/main.go

# =============================================================================
# Stage 2: Runtime - Minimal production image
# =============================================================================
FROM debian:bullseye-slim AS runtime

# Install runtime dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user
RUN groupadd -r flyte && useradd -r -g flyte flyte

# Copy binary from builder
COPY --from=builder /out/flytecopilot /usr/local/bin/flytecopilot

# Create data directories
RUN mkdir -p /var/flyte/inputs /var/flyte/outputs && \
    chown -R flyte:flyte /var/flyte

USER flyte

WORKDIR /var/flyte

ENTRYPOINT ["flytecopilot"]
