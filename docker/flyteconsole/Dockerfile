# FlyteConsole Dockerfile
# Builds the FlyteConsole web UI
#
# FlyteConsole is the web-based UI that provides:
# - Workflow visualization and monitoring
# - Task execution details
# - Log viewing
# - Launch plan management

ARG NODE_VERSION=18
ARG FLYTE_CONSOLE_VERSION=v1.20.1

# =============================================================================
# Stage 1: Builder - Build React application
# =============================================================================
FROM node:${NODE_VERSION}-bullseye AS builder

ARG FLYTE_CONSOLE_VERSION

WORKDIR /build

# Install build dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    && rm -rf /var/lib/apt/lists/*

# Clone FlyteConsole repository
RUN git clone --depth 1 --branch ${FLYTE_CONSOLE_VERSION} https://github.com/flyteorg/flyteconsole.git

WORKDIR /build/flyteconsole

# Install dependencies
RUN yarn install --frozen-lockfile

# Build production bundle
RUN yarn build:prod

# =============================================================================
# Stage 2: Runtime - Nginx to serve static files
# =============================================================================
FROM nginx:1.25-alpine AS runtime

# Copy custom nginx config
COPY nginx.conf /etc/nginx/nginx.conf

# Copy built assets from builder
COPY --from=builder /build/flyteconsole/dist /usr/share/nginx/html

# Create non-root user
RUN addgroup -S flyte && adduser -S flyte -G flyte && \
    chown -R flyte:flyte /usr/share/nginx/html && \
    chown -R flyte:flyte /var/cache/nginx && \
    chown -R flyte:flyte /var/log/nginx && \
    touch /var/run/nginx.pid && \
    chown -R flyte:flyte /var/run/nginx.pid

USER flyte

# Expose port
EXPOSE 8080

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
    CMD wget -q --spider http://localhost:8080/ || exit 1

CMD ["nginx", "-g", "daemon off;"]
