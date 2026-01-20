# Flyte 2 Experiments - Setup Guide

## Overview

Flyte is a Kubernetes-native workflow orchestration platform for building production-grade data, ML, and analytics pipelines. This guide covers running Flyte 2 locally using Docker with an embedded Kubernetes cluster.

---

## Architecture

### Three Logical Planes

```
┌─────────────────────────────────────────────────────────────────────────┐
│                            USER PLANE                                    │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐                   │
│  │   Flytekit   │  │ FlyteConsole │  │   Flytectl   │                   │
│  │ (Python SDK) │  │   (Web UI)   │  │    (CLI)     │                   │
│  └──────────────┘  └──────────────┘  └──────────────┘                   │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                          CONTROL PLANE                                   │
│  ┌──────────────────────────────────────────────────────────────────┐   │
│  │                         FlyteAdmin                                │   │
│  │  - REST/gRPC API        - Workflow DAG storage                   │   │
│  │  - Task definitions     - Launch plan management                 │   │
│  │  - Execution tracking   - Schedule handling                      │   │
│  └──────────────────────────────────────────────────────────────────┘   │
│  ┌──────────────┐  ┌──────────────┐                                     │
│  │  Datacatalog │  │FlyteScheduler│                                     │
│  │ (Artifacts)  │  │  (Cron jobs) │                                     │
│  └──────────────┘  └──────────────┘                                     │
└─────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────┐
│                           DATA PLANE                                     │
│  ┌──────────────────────────────────────────────────────────────────┐   │
│  │                       FlytePropeller                              │   │
│  │  - Kubernetes Operator  - Workflow execution engine              │   │
│  │  - Pod orchestration    - Task plugin dispatch                   │   │
│  │  - DAG state machine    - CRD management (flyteworkflow)         │   │
│  └──────────────────────────────────────────────────────────────────┘   │
│  ┌──────────────────────────────────────────────────────────────────┐   │
│  │                         Plugins                                   │   │
│  │  Container │ Spark │ Hive │ AWS Batch │ Sagemaker │ K8s-array    │   │
│  └──────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────┘
```

### Component Descriptions

| Component | Role | Port |
|-----------|------|------|
| **FlyteAdmin** | Core API service, stateless request processor, workflow metadata storage | HTTP: 8088, gRPC: 8089 |
| **FlytePropeller** | Kubernetes operator, executes workflows by launching pods | Profiler: 10254 |
| **Datacatalog** | Artifact storage and caching service | gRPC: 8089, HTTP: 8080 |
| **FlyteConsole** | React-based web UI for workflow visualization | 8080 |
| **FlyteScheduler** | Cron-based workflow scheduling | - |
| **Flytectl** | CLI tool for cluster management and workflow operations | - |

---

## Docker Images

### Core Components (cr.flyte.org)

| Image | Purpose |
|-------|---------|
| `cr.flyte.org/flyteorg/flyteadmin:v1.16.3` | Admin service |
| `cr.flyte.org/flyteorg/flytepropeller:v1.16.3` | Workflow execution engine |
| `cr.flyte.org/flyteorg/datacatalog:v1.16.3` | Artifact catalog |
| `cr.flyte.org/flyteorg/flyteconsole:v1.20.1` | Web UI |
| `cr.flyte.org/flyteorg/flytescheduler:v1.16.3` | Scheduler |
| `cr.flyte.org/flyteorg/flytecopilot:v1.16.3` | Sidecar for data movement |

### Sandbox Images (ghcr.io)

| Image | Purpose |
|-------|---------|
| `ghcr.io/flyteorg/flyte-sandbox-bundled` | All-in-one sandbox with k3s |
| `ghcr.io/flyteorg/flyte-sandbox` | Docker-in-Docker sandbox |
| `ghcr.io/flyteorg/flyte-binary` | Single binary Flyte deployment |
| `ghcr.io/flyteorg/flytekit:py3.x-latest` | Python SDK base image |

### Infrastructure Components (in sandbox)

| Component | Image | Port |
|-----------|-------|------|
| MinIO (S3-compatible) | `minio/minio` | 9000 (API), 30002 (NodePort) |
| PostgreSQL | `postgres:13` | 5432, 30001 (NodePort) |
| Docker Registry | `registry:2` | 5000, 30000 (NodePort) |
| Envoy Proxy | `envoyproxy/envoy` | 8000, 30080 (NodePort) |
| K3s | `rancher/k3s:v1.29.0-k3s1` | 6443 |

---

## Quick Start - Custom Local Setup

This project includes custom Dockerfiles and deployment configurations for running Flyte locally.

### Project Structure

```
flyte-2-experiments/
├── docker/                      # Custom Dockerfiles
│   ├── flyteadmin/             # FlyteAdmin control plane service
│   ├── flytepropeller/         # FlytePropeller data plane engine
│   ├── datacatalog/            # Datacatalog artifact service
│   ├── flyteconsole/           # FlyteConsole web UI
│   ├── flytecopilot/           # FlyteCopilot sidecar
│   ├── postgres/               # PostgreSQL with init scripts
│   └── minio/                  # MinIO S3-compatible storage
├── kubernetes/                  # Kubernetes manifests
│   ├── base/                   # Base Kustomize resources
│   ├── overlays/local/         # Local Kind cluster overlay
│   └── kind-config.yaml        # Kind cluster configuration
├── config/                      # Flyte configuration files
│   ├── flyteadmin.yaml
│   ├── flytepropeller.yaml
│   └── datacatalog.yaml
├── scripts/                     # Setup and utility scripts
│   ├── install-deps.sh
│   ├── setup-kind.sh
│   └── test.sh
├── docker-compose.yml           # Docker Compose configuration
└── Makefile                     # Build and deployment commands
```

### Option 1: Docker Compose (Simplest)

```bash
# Install dependencies
make install-deps

# Pull images and start all services
make all-docker

# Or step by step:
make docker-pull
make docker-up

# View logs
make docker-logs

# Stop services
make docker-down
```

**Access Points (Docker Compose):**
| Service | URL | Credentials |
|---------|-----|-------------|
| Flyte Console | http://localhost:8080 | - |
| FlyteAdmin API | http://localhost:8088 | - |
| MinIO Console | http://localhost:9001 | minio / miniostorage |
| PostgreSQL | localhost:5432 | flyte / flyte |

### Option 2: Kubernetes with Kind

```bash
# Install dependencies
make install-deps

# Create Kind cluster and deploy Flyte
make all-kind

# Or step by step:
make kind-create
make kind-deploy
make kind-status

# View logs
make kind-logs

# Delete cluster
make kind-delete
```

**Access Points (Kind):**
| Service | URL | Credentials |
|---------|-----|-------------|
| Flyte Console | http://localhost:30080 | - |
| FlyteAdmin API | http://localhost:30088 | - |
| MinIO Console | http://localhost:30901 | minio / miniostorage |
| PostgreSQL | localhost:30432 | flyte / flyte |

### Option 3: Official Flytectl Demo

```bash
# Install flytectl
make install-flytectl

# Start official demo cluster
flytectl demo start

# Stop demo cluster
flytectl demo teardown
```

**Access Points (Flytectl Demo):**
| Service | URL | Credentials |
|---------|-----|-------------|
| Flyte Console | http://localhost:30080/console | - |
| MinIO Console | http://localhost:30080/minio/login | minio / miniostorage |
| Kubernetes API | https://localhost:6443 | - |
| Docker Registry | localhost:30000 | - |
| PostgreSQL | localhost:30001 | postgres / postgres |
| MinIO API | localhost:30002 | minio / miniostorage |

---

## Make Commands Reference

```bash
# Help
make help                    # Show all available commands

# Docker Compose
make docker-pull            # Pull all required Docker images
make docker-up              # Start services
make docker-down            # Stop services
make docker-logs            # View all logs
make docker-clean           # Remove all resources and volumes
make all-docker             # Pull images and start (recommended)

# Kubernetes (Kind)
make kind-create            # Create Kind cluster
make kind-deploy            # Deploy Flyte to cluster
make kind-delete            # Delete cluster
make kind-status            # Show deployment status
make kind-logs              # View Flyte logs
make kind-port-forward      # Port forward services
make all-kind               # Create cluster and deploy (recommended)

# Testing
make test                   # Run deployment tests
make validate               # Validate K8s manifests

# Cleanup
make clean                  # Remove all resources
```

---

## Install Script Breakdown (flytectl/install.sh)

### Script Flow

```
1. Detect OS & Architecture
   └── uname_os() / uname_arch()
   └── Supports: darwin/linux/windows × amd64/arm64/i386

2. Resolve Version
   └── tag_to_version() queries GitHub API
   └── Looks for tags prefixed with "flytectl/"

3. Download Binary
   └── http_download() uses curl/wget
   └── Downloads from GitHub releases
   └── Format: flytectl_{version}_{os}_{arch}.tar.gz

4. Verify Checksum
   └── hash_sha256_verify()
   └── SHA256 validation against checksums.txt

5. Install
   └── untar() extracts to ./bin/ (default)
   └── Binary ready at ./bin/flytectl
```

### Key Functions

| Function | Purpose |
|----------|---------|
| `uname_os()` | Detect operating system (darwin/linux/windows) |
| `uname_arch()` | Detect CPU architecture (amd64/arm64/i386) |
| `tag_to_version()` | Query GitHub API for release versions |
| `http_download()` | Download files using curl or wget |
| `hash_sha256_verify()` | Verify SHA256 checksums |
| `untar()` | Extract tar.gz (Unix) or zip (Windows) |

### Supported Platforms

- macOS: Intel (amd64), Apple Silicon (arm64)
- Linux: x86_64 (amd64), ARM64, i386
- Windows: amd64

---

## Helm Charts

### Available Charts

| Chart | Purpose | Components |
|-------|---------|------------|
| `flyte` | Full sandbox deployment | All components |
| `flyte-binary` | Single executable deployment | Minimal |
| `flyte-core` | Production multi-cluster | Admin, Propeller, Datacatalog, Console |
| `flyte-deps` | Dependencies only | Postgres, MinIO |
| `flyte-sandbox` | Local development | k3s bundle |
| `flyteagent` | Agent deployment | External task agents |

### Install with Helm

```bash
# Add Flyte repo
helm repo add flyteorg https://flyteorg.github.io/flyte

# Install flyte-binary (simplest)
helm install flyte-backend flyteorg/flyte-binary -n flyte --create-namespace

# Install flyte-core (production)
helm install flyte-backend flyteorg/flyte-core -n flyte --create-namespace -f values.yaml
```

---

## Configuration

### Task Resource Defaults

```yaml
task_resources:
  defaults:
    cpu: 100m
    memory: 200Mi
    storage: 5Mi
  limits:
    cpu: 2
    memory: 1Gi
    storage: 20Mi
    gpu: 1
```

### Storage Configuration

```yaml
storage:
  type: s3
  connection:
    endpoint: http://minio.flyte:9000
    access-key: minio
    secret-key: miniostorage
    region: us-east-1
  container: my-s3-bucket
```

### Database Configuration

```yaml
database:
  postgres:
    host: postgres.flyte
    port: 5432
    dbname: flyte
    username: postgres
    password: postgres
```

---

## Workflow Development

### Build and Push Images

```bash
# Tag for local registry
docker build -t localhost:30000/my-workflow:v1 .

# Push to sandbox registry
docker push localhost:30000/my-workflow:v1
```

### Register Workflows

```bash
# Using pyflyte
pyflyte register --project my-project --domain development workflows/

# Using flytectl
flytectl register files --project my-project --domain development --archive workflows.tar.gz
```

### Run Workflows

```bash
# Using pyflyte
pyflyte run --remote workflows/my_workflow.py my_task

# Using flytectl
flytectl create execution --project my-project --domain development -n my-workflow
```

---

## FlyteAdmin REST API

### OpenAPI/Swagger Spec

The full OpenAPI specification is available at:
```
https://raw.githubusercontent.com/flyteorg/flyte/master/flyteidl/gen/pb-go/gateway/flyteidl/service/admin.swagger.json
```

### Base URL

```
http://localhost:8088/api/v1/
```

### Key Endpoints

| Category | Endpoint | Method | Description |
|----------|----------|--------|-------------|
| **Health** | `/healthcheck` | GET | Health check |
| **Projects** | `/projects` | GET | List all projects |
| | `/projects` | POST | Register a project |
| | `/projects/{id}` | GET | Get project details |
| **Workflows** | `/workflows/{project}/{domain}` | GET | List workflows |
| | `/workflows/{project}/{domain}/{name}/{version}` | GET | Get workflow |
| **Tasks** | `/tasks/{project}/{domain}` | GET | List tasks |
| | `/tasks/{project}/{domain}/{name}/{version}` | GET | Get task |
| **Executions** | `/executions` | POST | Create execution |
| | `/executions/{project}/{domain}` | GET | List executions |
| | `/executions/{project}/{domain}/{name}` | GET | Get execution |
| | `/executions/{project}/{domain}/{name}` | DELETE | Terminate execution |
| **Launch Plans** | `/launch_plans/{project}/{domain}` | GET | List launch plans |
| | `/launch_plans` | POST | Create launch plan |
| **Events** | `/events/workflows` | POST | Create workflow event |
| | `/events/tasks` | POST | Create task event |

### Example API Calls

```bash
# Health check
curl http://localhost:8088/healthcheck

# List projects
curl http://localhost:8088/api/v1/projects

# Get specific project
curl http://localhost:8088/api/v1/projects/flytesnacks

# List executions in a project/domain
curl http://localhost:8088/api/v1/executions/flytesnacks/development

# List workflows
curl http://localhost:8088/api/v1/workflows/flytesnacks/development
```

---

## Troubleshooting

### Common Issues

**Port Conflicts:**
```bash
# Check if ports are in use
lsof -i :6443  # Kubernetes API
lsof -i :30080 # Flyte Console

# Docker Desktop Kubernetes conflict - disable it or use different port
```

**Cluster Not Starting:**
```bash
# Remove existing cluster and restart
flytectl demo teardown
flytectl demo start --force
```

**Check Logs:**
```bash
# Flyte admin logs
kubectl logs -n flyte -l app=flyte-sandbox -c flyte-sandbox

# Propeller logs
kubectl logs -n flyte -l app.kubernetes.io/name=flytepropeller
```

---

## Project Commands

```bash
# Start local environment
flytectl demo start

# Stop local environment
flytectl demo teardown

# View cluster status
flytectl demo status

# Update kubeconfig
flytectl demo kubeconfig

# Run workflow
pyflyte run --remote my_workflow.py my_task
```

---

## References

- [Flyte Documentation](https://docs.flyte.org/)
- [Flyte GitHub](https://github.com/flyteorg/flyte)
- [Helm Charts](https://github.com/flyteorg/flyte/tree/master/charts)
- [flytectl Reference](https://docs.flyte.org/projects/flytectl/)
- [Flytekit Python SDK](https://docs.flyte.org/projects/flytekit/)

---

## Version Info

- Flyte: v1.16.3+
- K3s: v1.29.0
- Kubernetes: 1.29+
- Docker: 20.10+
