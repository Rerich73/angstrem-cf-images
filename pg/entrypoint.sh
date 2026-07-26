#!/bin/sh
# cf-pg-shared entrypoint (POSIX sh).
# 1. Читаем секреты из Infisical.
# 2. Мапим PG_MAIN_PASSWORD -> POSTGRES_PASSWORD.
# 3. Передаём управление стандартному postgres entrypoint.

set -eu

: "${INFISICAL_CLIENT_ID:?INFISICAL_CLIENT_ID is required}"
: "${INFISICAL_CLIENT_SECRET:?INFISICAL_CLIENT_SECRET is required}"
: "${INFISICAL_PROJECT_ID:?INFISICAL_PROJECT_ID is required}"
: "${INFISICAL_DOMAIN:?INFISICAL_DOMAIN is required}"

INFISICAL_TOKEN=$(infisical login \
    --method=universal-auth \
    --client-id="$INFISICAL_CLIENT_ID" \
    --client-secret="$INFISICAL_CLIENT_SECRET" \
    --domain="$INFISICAL_DOMAIN" \
    --plain --silent)
export INFISICAL_TOKEN

if [ -z "$INFISICAL_TOKEN" ]; then
    echo "cf-pg-shared: infisical login FAILED" >&2
    exit 1
fi
echo "cf-pg-shared: infisical login OK (token len=${#INFISICAL_TOKEN})"

INF_TMP=$(mktemp)
infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/db       --format=dotenv --domain="$INFISICAL_DOMAIN" --silent >> "$INF_TMP"
infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/n8n      --format=dotenv --domain="$INFISICAL_DOMAIN" --silent >> "$INF_TMP"
infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/directus --format=dotenv --domain="$INFISICAL_DOMAIN" --silent >> "$INF_TMP"

set -a
# shellcheck disable=SC1090
. "$INF_TMP"
set +a
rm -f "$INF_TMP"

# ---- Map to Postgres vars ----
export POSTGRES_PASSWORD="${PG_MAIN_PASSWORD:?PG_MAIN_PASSWORD not found in Infisical /db}"
export POSTGRES_USER="postgres"
export POSTGRES_DB="postgres"

echo "cf-pg-shared: secrets loaded."

# ---- Start crond in background for daily pg_dump backups ----
# crond -f -l 8 = foreground, log level 8 (verbose to stdout).
# We background it here so postgres can still be PID 1.
# Runs as postgres user (crontab is at /etc/crontabs/postgres).
crond -b -l 6
echo "cf-pg-shared: crond started for /etc/crontabs/postgres (daily backup at 00:00 UTC)."

echo "cf-pg-shared: starting postgres..."
exec docker-entrypoint.sh "$@"
