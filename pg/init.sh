#!/usr/bin/env bash
# init.sh — создаёт БД и пользователей для n8n и directus.
# Запускается только при первом старте, когда PGDATA пустая.
# Все переменные (N8N_DB_PASSWORD, DIRECTUS_DB_PASSWORD) уже установлены entrypoint.sh
# через infisical export.

set -euo pipefail

: "${N8N_DB_PASSWORD:?N8N_DB_PASSWORD is required}"
: "${DIRECTUS_DB_PASSWORD:?DIRECTUS_DB_PASSWORD is required}"

echo "cf-pg-shared init: creating databases and users..."

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-EOSQL
    -- n8n
    CREATE USER n8n WITH PASSWORD '$N8N_DB_PASSWORD';
    CREATE DATABASE n8n OWNER n8n;
    GRANT ALL PRIVILEGES ON DATABASE n8n TO n8n;

    -- directus
    CREATE USER directus WITH PASSWORD '$DIRECTUS_DB_PASSWORD';
    CREATE DATABASE directus OWNER directus;
    GRANT ALL PRIVILEGES ON DATABASE directus TO directus;
EOSQL

echo "cf-pg-shared init: databases 'n8n' and 'directus' created."
