# MinIO Dockerfile for Flyte
# S3-compatible object storage for Flyte
#
# MinIO stores:
# - Task inputs and outputs
# - Raw data blobs
# - Workflow artifacts
# - Intermediate data between tasks

FROM minio/minio:latest

# Environment defaults
ENV MINIO_ROOT_USER=minio
ENV MINIO_ROOT_PASSWORD=miniostorage
ENV MINIO_BROWSER=on

# Create default bucket directory
RUN mkdir -p /data/flyte

# Expose ports
# API port
EXPOSE 9000
# Console port
EXPOSE 9001

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=10s --retries=3 \
    CMD curl -f http://localhost:9000/minio/health/live || exit 1

# Start MinIO server
ENTRYPOINT ["minio"]
CMD ["server", "/data", "--console-address", ":9001"]
