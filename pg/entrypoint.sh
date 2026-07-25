#!/usr/bin/env bash
# cf-pg-shared entrypoint.
# 1. Читаем секреты из Infisical (папки /db, /n8n, /directus).
# 2. Мапим PG_MAIN_PASSWORD -> POSTGRES_PASSWORD.
# 3. Передаём управление стандартному postgres entrypoint.

set -euo pipefail

: "${INFISICAL_CLIENT_ID:?INFISICAL_CLIENT_ID is required}"
: "${INFISICAL_CLIENT_SECRET:?INFISICAL_CLIENT_SECRET is required}"
: "${INFISICAL_PROJECT_ID:?INFISICAL_PROJECT_ID is required}"
: "${INFISICAL_DOMAIN:?INFISICAL_DOMAIN is required}"

# Логинимся и получаем токен (сохраняем в переменной).
export INFISICAL_TOKEN
INFISICAL_TOKEN=$(infisical login \
    --method=universal-auth \
    --client-id="$INFISICAL_CLIENT_ID" \
    --client-secret="$INFISICAL_CLIENT_SECRET" \
    --domain="$INFISICAL_DOMAIN" \
    --plain --silent)

if [ -z "$INFISICAL_TOKEN" ]; then
    echo "cf-pg-shared: infisical login FAILED" >&2
    exit 1
fi
echo "cf-pg-shared: infisical login OK (token len=${#INFISICAL_TOKEN})"

# Экспортируем секреты через infisical run.
# --recursive не подходит — берёт всё, но CLI не поддерживает merge из нескольких paths через один вызов.
# Используем несколько --path через infisical run: собираем ENV в скрипте вручную.

# Получаем секреты из /db, /n8n, /directus через infisical export (dotenv формат).
DB_ENV=$(infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/db --format=dotenv --domain="$INFISICAL_DOMAIN" --silent)
N8N_ENV=$(infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/n8n --format=dotenv --domain="$INFISICAL_DOMAIN" --silent)
DIRECTUS_ENV=$(infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/directus --format=dotenv --domain="$INFISICAL_DOMAIN" --silent)

# Загружаем в текущий shell (source не работает из строки — используем eval с exports).
while IFS= read -r line; do
    [ -z "$line" ] && continue
    [[ "$line" == \#* ]] && continue
    export "$line"
done <<< "$DB_ENV
$N8N_ENV
$DIRECTUS_ENV"

# Мапим PG_MAIN_PASSWORD -> POSTGRES_PASSWORD (главный root пароль).
export POSTGRES_PASSWORD="${PG_MAIN_PASSWORD:?PG_MAIN_PASSWORD not found in Infisical /db}"
export POSTGRES_USER="postgres"
export POSTGRES_DB="postgres"

echo "cf-pg-shared: secrets loaded. Starting postgres..."

# Передаём управление стандартному postgres entrypoint.
exec docker-entrypoint.sh "$@"
