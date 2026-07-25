#!/bin/sh
# init.sh — создаёт БД и пользователей для n8n и directus (POSIX sh).
# Запускается только при первом старте, когда PGDATA пустая.
# Переменные N8N_DB_PASSWORD, DIRECTUS_DB_PASSWORD уже установлены entrypoint.sh.

set -eu

: "${N8N_DB_PASSWORD:?N8N_DB_PASSWORD is required}"
: "${DIRECTUS_DB_PASSWORD:?DIRECTUS_DB_PASSWORD is required}"

echo "cf-pg-shared init: creating databases and users..."

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-EOSQL
    CREATE USER n8n WITH PASSWORD '$N8N_DB_PASSWORD';
    CREATE DATABASE n8n OWNER n8n;
    GRANT ALL PRIVILEGES ON DATABASE n8n TO n8n;

    CREATE USER directus WITH PASSWORD '$DIRECTUS_DB_PASSWORD';
    CREATE DATABASE directus OWNER directus;
    GRANT ALL PRIVILEGES ON DATABASE directus TO directus;
EOSQL

echo "cf-pg-shared init: databases 'n8n' and 'directus' created."
