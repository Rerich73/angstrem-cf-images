#!/bin/sh
# cf-directus entrypoint (POSIX sh).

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
    echo "cf-directus: infisical login FAILED" >&2
    exit 1
fi
echo "cf-directus: infisical login OK"

INF_TMP=$(mktemp)
infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/db       --format=dotenv --domain="$INFISICAL_DOMAIN" --silent >> "$INF_TMP"
infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/directus --format=dotenv --domain="$INFISICAL_DOMAIN" --silent >> "$INF_TMP"

set -a
# shellcheck disable=SC1090
. "$INF_TMP"
set +a
rm -f "$INF_TMP"

# ---- Directus DB ----
export DB_CLIENT=pg
export DB_HOST="${CF_PG_HOST:-cf-pg-shared}"
export DB_PORT="${CF_PG_PORT:-5432}"
export DB_DATABASE=directus
export DB_USER=directus
export DB_PASSWORD="${DIRECTUS_DB_PASSWORD:?DIRECTUS_DB_PASSWORD not found}"

# ---- Directus core ----
export KEY="${DIRECTUS_KEY:?DIRECTUS_KEY not found}"
export SECRET="${DIRECTUS_SECRET:?DIRECTUS_SECRET not found}"
export ADMIN_EMAIL="${DIRECTUS_ADMIN_EMAIL:?DIRECTUS_ADMIN_EMAIL not found}"
export ADMIN_PASSWORD="${DIRECTUS_ADMIN_PASSWORD:?DIRECTUS_ADMIN_PASSWORD not found}"
export PUBLIC_URL="${PUBLIC_URL:-https://cms.factory.angstrem-mebel.pro}"

echo "cf-directus: starting Directus with DB=directus@$DB_HOST:$DB_PORT"

# Штатный образ directus/directus:latest использует такой CMD:
#   sh -c 'node cli.js bootstrap && pm2-runtime start ecosystem.config.cjs'
# WORKDIR у него /directus.
cd /directus
echo "cf-directus: running bootstrap..."
node cli.js bootstrap
echo "cf-directus: launching pm2-runtime..."
exec pm2-runtime start ecosystem.config.cjs
