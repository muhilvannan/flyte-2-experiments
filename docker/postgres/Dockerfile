# PostgreSQL Dockerfile for Flyte
# Customized PostgreSQL with Flyte database initialization
#
# PostgreSQL stores:
# - Workflow definitions and versions
# - Task definitions
# - Execution metadata and history
# - Launch plans and schedules

FROM postgres:15-bullseye

# Environment defaults
ENV POSTGRES_USER=flyte
ENV POSTGRES_PASSWORD=flyte
ENV POSTGRES_DB=flyte

# Copy initialization scripts
COPY init-databases.sql /docker-entrypoint-initdb.d/

# Expose PostgreSQL port
EXPOSE 5432

# Health check
HEALTHCHECK --interval=10s --timeout=5s --start-period=30s --retries=5 \
    CMD pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB} || exit 1
