# Flyte 2 Local Development Setup

Local development environment for Flyte 2 on Kubernetes in Docker.

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         USER PLANE                               │
│    ┌─────────────┐   ┌─────────────┐   ┌─────────────┐          │
│    │  Flytekit   │   │FlyteConsole │   │  Flytectl   │          │
│    │ (Python SDK)│   │  (Web UI)   │   │   (CLI)     │          │
│    └─────────────┘   └─────────────┘   └─────────────┘          │
└─────────────────────────────────────────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────────┐
│                       CONTROL PLANE                              │
│    ┌─────────────────────────────────────────────────────┐      │
│    │                    FlyteAdmin                        │      │
│    │  REST/gRPC API • Workflow Storage • Scheduling       │      │
│    └─────────────────────────────────────────────────────┘      │
│    ┌─────────────┐   ┌─────────────┐                            │
│    │ Datacatalog │   │  Scheduler  │                            │
│    │ (Artifacts) │   │ (Cron jobs) │                            │
│    └─────────────┘   └─────────────┘                            │
└─────────────────────────────────────────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────────┐
│                        DATA PLANE                                │
│    ┌─────────────────────────────────────────────────────┐      │
│    │                  FlytePropeller                      │      │
│    │  K8s Operator • DAG Execution • Pod Orchestration    │      │
│    └─────────────────────────────────────────────────────┘      │
│    ┌─────────────────────────────────────────────────────┐      │
│    │  Plugins: Container │ Spark │ K8s-array │ Sidecar   │      │
│    └─────────────────────────────────────────────────────┘      │
└─────────────────────────────────────────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────────┐
│                       INFRASTRUCTURE                             │
│    ┌─────────────┐   ┌─────────────┐   ┌─────────────┐          │
│    │ PostgreSQL  │   │    MinIO    │   │     K3s     │          │
│    │ (Database)  │   │(S3 Storage) │   │(Kubernetes) │          │
│    └─────────────┘   └─────────────┘   └─────────────┘          │
└─────────────────────────────────────────────────────────────────┘
```

## Docker Images

### Flyte Core Components

| Image | Version | Purpose | Ports |
|-------|---------|---------|-------|
| `cr.flyte.org/flyteorg/flyteadmin` | v1.16.3 | Control plane API service | 8088 (HTTP), 8089 (gRPC) |
| `cr.flyte.org/flyteorg/flytepropeller` | v1.16.3 | Workflow execution engine | 10254 (Profiler) |
| `cr.flyte.org/flyteorg/datacatalog` | v1.16.3 | Artifact caching service | 8080 (HTTP), 8089 (gRPC) |
| `cr.flyte.org/flyteorg/flyteconsole` | v1.20.1 | Web UI | 8080 |
| `cr.flyte.org/flyteorg/flytecopilot` | v1.16.3 | Data movement sidecar | - |
| `cr.flyte.org/flyteorg/flytescheduler` | v1.16.3 | Workflow scheduler | - |

### Infrastructure Components

| Image | Version | Purpose | Ports |
|-------|---------|---------|-------|
| `postgres` | 15-bookworm | Database | 5432 |
| `minio/minio` | latest | S3-compatible storage | 9000 (API), 9001 (Console) |
| `minio/mc` | latest | MinIO client (init) | - |

### Sandbox Images (Alternative)

| Image | Purpose |
|-------|---------|
| `ghcr.io/flyteorg/flyte-sandbox-bundled` | All-in-one with K3s |
| `ghcr.io/flyteorg/flyte-binary` | Single binary deployment |
| `rancher/k3s:v1.29.0-k3s1` | Lightweight Kubernetes |

## Quick Start

```bash
# Docker Compose (uses pre-built official images)
make docker-pull   # Pull images first
make docker-up     # Start services

# Or all-in-one:
make all-docker

# Kubernetes (Kind)
make all-kind
```

## Access Points

| Service | Docker Compose | Kind |
|---------|---------------|------|
| Console | http://localhost:8080 | http://localhost:30080 |
| Admin API | http://localhost:8088 | http://localhost:30088 |
| MinIO | http://localhost:9001 | http://localhost:30901 |

**MinIO Credentials:** `minio` / `miniostorage`

## Pull Images

```bash
# Using Makefile (recommended)
make docker-pull

# Or manually:
docker pull cr.flyte.org/flyteorg/flyteadmin:v1.16.3
docker pull cr.flyte.org/flyteorg/datacatalog:v1.16.3
docker pull cr.flyte.org/flyteorg/flyteconsole:v1.20.1
docker pull postgres:15-bookworm
docker pull minio/minio:latest
docker pull minio/mc:latest

# For Kind cluster
docker pull kindest/node:v1.29.0
```

## Commands

```bash
make help          # Show all commands
make docker-pull   # Pull required images
make docker-up     # Start with Docker Compose
make docker-down   # Stop Docker Compose
make all-docker    # Pull + start (recommended)
make all-kind      # Deploy to Kind cluster
make kind-delete   # Delete Kind cluster
make clean         # Clean everything
```

See [CLAUDE.md](CLAUDE.md) for detailed documentation.
