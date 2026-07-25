# cf-pg-shared — PostgreSQL 16 + Infisical CLI
# Shared PostgreSQL для coding-factory: две базы (n8n, directus).
# Секреты (PG_MAIN_PASSWORD, N8N_DB_PASSWORD, DIRECTUS_DB_PASSWORD) читаются
# runtime identity из Infisical по INFISICAL_CLIENT_ID/SECRET.

FROM postgres:16-alpine

# --- Infisical CLI ---
# Официальный статический бинарь для Alpine.
ARG INFISICAL_VERSION=0.43.114
RUN apk add --no-cache curl bash ca-certificates \
    && curl -sSL "https://github.com/Infisical/infisical/releases/download/infisical-cli%2Fv${INFISICAL_VERSION}/infisical_${INFISICAL_VERSION}_linux_amd64.tar.gz" \
       -o /tmp/inf.tgz \
    && tar -xzf /tmp/inf.tgz -C /usr/local/bin infisical \
    && chmod +x /usr/local/bin/infisical \
    && rm /tmp/inf.tgz \
    && infisical --version

# --- Init script ---
# Создаёт БД n8n и directus + отдельных пользователей при первом запуске.
# Запускается только когда PGDATA пустая (стандартное поведение postgres image).
COPY init.sh /docker-entrypoint-initdb.d/00-create-dbs.sh
RUN chmod +x /docker-entrypoint-initdb.d/00-create-dbs.sh

# --- Entrypoint ---
# Оригинальный entrypoint postgres читает POSTGRES_PASSWORD, POSTGRES_DB, POSTGRES_USER из env.
# Мы инжектим их через Infisical: PG_MAIN_PASSWORD -> POSTGRES_PASSWORD,
# N8N_DB_PASSWORD и DIRECTUS_DB_PASSWORD доступны init-скрипту.
# infisical run --recursive подхватывает секреты из /db, /n8n, /directus.

# Wrapper:
COPY entrypoint.sh /usr/local/bin/cf-entrypoint.sh
RUN chmod +x /usr/local/bin/cf-entrypoint.sh

ENTRYPOINT ["/usr/local/bin/cf-entrypoint.sh"]
CMD ["postgres"]
