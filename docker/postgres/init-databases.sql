-- Flyte PostgreSQL Database Initialization
-- Creates required databases for FlyteAdmin and Datacatalog

-- Create flyteadmin database (if not using default 'flyte')
-- FlyteAdmin uses this for workflow metadata, executions, etc.
CREATE DATABASE flyteadmin;

-- Create datacatalog database
-- Datacatalog uses this for artifact metadata and caching
CREATE DATABASE datacatalog;

-- Grant privileges
GRANT ALL PRIVILEGES ON DATABASE flyteadmin TO flyte;
GRANT ALL PRIVILEGES ON DATABASE datacatalog TO flyte;

-- Connect to flyteadmin and set up extensions
\c flyteadmin
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Connect to datacatalog and set up extensions
\c datacatalog
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Log completion
\echo 'Flyte databases initialized successfully'
