#!/usr/bin/env bash
# cf-directus entrypoint.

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
    echo "cf-directus: infisical login FAILED" >&2
    exit 1
fi
echo "cf-directus: infisical login OK"

DB_ENV=$(infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/db --format=dotenv --domain="$INFISICAL_DOMAIN" --silent)
DIRECTUS_ENV=$(infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/directus --format=dotenv --domain="$INFISICAL_DOMAIN" --silent)

while IFS= read -r line; do
    [ -z "$line" ] && continue
    [[ "$line" == \#* ]] && continue
    export "$line"
done <<< "$DB_ENV
$DIRECTUS_ENV"

# --- Мапим на переменные Directus ---
export DB_CLIENT=pg
export DB_HOST="${CF_PG_HOST:-cf-pg-shared}"
export DB_PORT="${CF_PG_PORT:-5432}"
export DB_DATABASE=directus
export DB_USER=directus
export DB_PASSWORD="${DIRECTUS_DB_PASSWORD:?DIRECTUS_DB_PASSWORD not found}"

export KEY="${DIRECTUS_KEY:?DIRECTUS_KEY not found}"
export SECRET="${DIRECTUS_SECRET:?DIRECTUS_SECRET not found}"
export ADMIN_EMAIL="${DIRECTUS_ADMIN_EMAIL:?DIRECTUS_ADMIN_EMAIL not found}"
export ADMIN_PASSWORD="${DIRECTUS_ADMIN_PASSWORD:?DIRECTUS_ADMIN_PASSWORD not found}"

export PUBLIC_URL="${PUBLIC_URL:-https://cms.factory.angstrem-mebel.pro}"

echo "cf-directus: starting Directus with DB=directus@$DB_HOST:$DB_PORT"
exec /directus/entrypoint.sh "$@"
