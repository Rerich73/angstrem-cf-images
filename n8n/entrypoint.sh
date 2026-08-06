#!/bin/sh
# cf-n8n entrypoint (POSIX sh — совместим с hardened Alpine без bash).
# 1. Логинимся в Infisical.
# 2. Экспортируем /db + /n8n секреты.
# 3. Мапим на переменные n8n.
# 4. Запускаем n8n.

set -eu

# ---- required ENV ----
: "${INFISICAL_CLIENT_ID:?INFISICAL_CLIENT_ID is required}"
: "${INFISICAL_CLIENT_SECRET:?INFISICAL_CLIENT_SECRET is required}"
: "${INFISICAL_PROJECT_ID:?INFISICAL_PROJECT_ID is required}"
: "${INFISICAL_DOMAIN:?INFISICAL_DOMAIN is required}"

# ---- login ----
INFISICAL_TOKEN=$(infisical login \
    --method=universal-auth \
    --client-id="$INFISICAL_CLIENT_ID" \
    --client-secret="$INFISICAL_CLIENT_SECRET" \
    --domain="$INFISICAL_DOMAIN" \
    --plain --silent)
export INFISICAL_TOKEN

if [ -z "$INFISICAL_TOKEN" ]; then
    echo "cf-n8n: infisical login FAILED" >&2
    exit 1
fi
echo "cf-n8n: infisical login OK"
echo "cf-n8n: infisical domain=$INFISICAL_DOMAIN projectId=$INFISICAL_PROJECT_ID"

# ---- export secrets ----
# Собираем dotenv из двух путей в один tmp-файл, потом source.
INF_TMP=$(mktemp)
infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/db       --format=dotenv --domain="$INFISICAL_DOMAIN" --silent >> "$INF_TMP"
infisical export --projectId="$INFISICAL_PROJECT_ID" --env=prod --path=/n8n      --format=dotenv --domain="$INFISICAL_DOMAIN" --silent >> "$INF_TMP"

# Источник: dotenv-формат Infisical это KEY='VALUE' (одинарные кавычки).
# set -a + . делает всё в файле экспортированными переменными.
set -a
# shellcheck disable=SC1090
. "$INF_TMP"
set +a
rm -f "$INF_TMP"

# ---- map to n8n vars ----
export DB_TYPE=postgresdb
export DB_POSTGRESDB_HOST="${CF_PG_HOST:-cf-pg-shared}"
export DB_POSTGRESDB_PORT="${CF_PG_PORT:-5432}"
export DB_POSTGRESDB_DATABASE=n8n
export DB_POSTGRESDB_USER=n8n
export DB_POSTGRESDB_PASSWORD="${N8N_DB_PASSWORD:?N8N_DB_PASSWORD not found}"

export N8N_ENCRYPTION_KEY="${N8N_ENCRYPTION_KEY:?N8N_ENCRYPTION_KEY not found}"

# ---- наблюдаемость секретов ----
# Печатаем длину и 8 символов md5 вместо самих значений — достаточно,
# чтобы свериться с базой/Infisical, но не раскрывает секрет.
# Сверка на стороне Postgres:
#   printf '%s' '<пароль>' | md5sum | cut -c1-8
secret_fp() {
    printf '%s' "$1" | md5sum 2>/dev/null | cut -c1-8
}
echo "cf-n8n: N8N_DB_PASSWORD len=${#DB_POSTGRESDB_PASSWORD} md5=$(secret_fp "$DB_POSTGRESDB_PASSWORD")"
echo "cf-n8n: N8N_ENCRYPTION_KEY len=${#N8N_ENCRYPTION_KEY} md5=$(secret_fp "$N8N_ENCRYPTION_KEY")"

# Предупреждаем о символах, которые могут исказиться при dotenv-sourcing.
case "$DB_POSTGRESDB_PASSWORD" in
    *[!A-Za-z0-9]*)
        echo "cf-n8n: WARNING — N8N_DB_PASSWORD содержит не только буквы/цифры; при sourcing dotenv возможно искажение" >&2
        ;;
esac

export N8N_HOST="${N8N_HOST:-n8n.factory.angstrem-mebel.pro}"
export N8N_PROTOCOL="${N8N_PROTOCOL:-https}"
export N8N_PORT="${N8N_PORT:-5678}"
export WEBHOOK_URL="${WEBHOOK_URL:-https://n8n.factory.angstrem-mebel.pro/}"

# ---- защита от двойного имени бинаря ----
# Штатный /docker-entrypoint.sh образа n8nio/n8n делает `exec n8n "$@"`,
# поэтому первым аргументом должна идти sub-команда (start/worker/webhook),
# а не слово "n8n". Иначе получаем: Error: Command "n8n" not found.
if [ "${1:-}" = "n8n" ]; then
    echo "cf-n8n: отбрасываю лишний аргумент 'n8n' (устаревший CMD)" >&2
    shift
fi

echo "cf-n8n: starting n8n with DB=n8n@$DB_POSTGRESDB_HOST:$DB_POSTGRESDB_PORT"
echo "cf-n8n: exec /docker-entrypoint.sh $*"
exec /docker-entrypoint.sh "$@"
