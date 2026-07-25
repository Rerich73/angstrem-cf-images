#!/usr/bin/env bash
# cf-n8n entrypoint.
# 1. Логинимся в Infisical.
# 2. Экспортируем /db + /n8n секреты.
# 3. Мапим на переменные n8n.
# 4. Запускаем n8n.

set -euo pipefail

: "${INFISICAL_CLIENT_ID:?INFISICAL_CLIENT_ID is required}"
: "${INFISICAL_CLIENT_SECRET:?INFISICAL_CLIENT_SECRET is required}"
: "${INFISICAL_PROJECT_ID:?INFISICAL_PROJECT_ID is required}"
: "${INFISICAL_DOMAIN:?INFISICAL_DOMAIN is required}"

export INFISICAL_TOKEN
INFISICAL_TOKEN=$(infisical login \
    --method=universal-auth \
    --client-id="$INFISICAL_CLIENT_ID" \
    --client-secret="$INFISICAL_CLIENT_SECRET" \
    --domain="$INFISICAL_DOMAIN" \
    --plain --silent)

if [ -z "$INFISICAL_TOKEN" ]; then
    echo "cf-n8n: infisical login FAILED" >&2
    exit 1
fi
echo "cf-n8n: infisical login OK"

DB_ENV=$(infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/db --format=dotenv --domain="$INFISICAL_DOMAIN" --silent)
N8N_ENV=$(infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/n8n --format=dotenv --domain="$INFISICAL_DOMAIN" --silent)

while IFS= read -r line; do
    [ -z "$line" ] && continue
    [[ "$line" == \#* ]] && continue
    export "$line"
done <<< "$DB_ENV
$N8N_ENV"

# --- Мапим на переменные n8n ---
export DB_TYPE=postgresdb
export DB_POSTGRESDB_HOST="${CF_PG_HOST:-cf-pg-shared}"
export DB_POSTGRESDB_PORT="${CF_PG_PORT:-5432}"
export DB_POSTGRESDB_DATABASE=n8n
export DB_POSTGRESDB_USER=n8n
export DB_POSTGRESDB_PASSWORD="${N8N_DB_PASSWORD:?N8N_DB_PASSWORD not found}"

export N8N_ENCRYPTION_KEY="${N8N_ENCRYPTION_KEY:?N8N_ENCRYPTION_KEY not found}"

# n8n host/port/webhook — задаются через ENV контейнера, не секреты.
export N8N_HOST="${N8N_HOST:-n8n.factory.angstrem-mebel.pro}"
export N8N_PROTOCOL="${N8N_PROTOCOL:-https}"
export N8N_PORT="${N8N_PORT:-5678}"
export WEBHOOK_URL="${WEBHOOK_URL:-https://n8n.factory.angstrem-mebel.pro/}"

echo "cf-n8n: starting n8n with DB=n8n@$DB_POSTGRESDB_HOST:$DB_POSTGRESDB_PORT"
exec /docker-entrypoint.sh "$@"
