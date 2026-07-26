# cf-pg-shared — PostgreSQL 16 + Infisical CLI + backup cron
# Shared PostgreSQL для coding-factory: две базы (n8n, directus).
# Секреты (PG_MAIN_PASSWORD, N8N_DB_PASSWORD, DIRECTUS_DB_PASSWORD) читаются
# runtime identity из Infisical по INFISICAL_CLIENT_ID/SECRET.
# Backup: pg_dump ежедневно в 00:00 UTC (03:00 MSK) → /var/backups/postgres
#         (см. второй volume cf-pg-backup, RWX, для SFTP-скачивания).

FROM postgres:16-alpine

# --- Cron (dcron) для запуска pg_dump ---
RUN apk add --no-cache dcron su-exec

# --- Infisical CLI ---
# Используем wget + tar (есть даже в hardened Alpine, где apk удалён).
ARG INFISICAL_VERSION=0.41.90
RUN wget -q -O /tmp/inf.tgz "https://github.com/Infisical/infisical/releases/download/infisical-cli%2Fv${INFISICAL_VERSION}/infisical_${INFISICAL_VERSION}_linux_amd64.tar.gz" \
    && tar -xzf /tmp/inf.tgz -C /usr/local/bin infisical \
    && chmod +x /usr/local/bin/infisical \
    && rm /tmp/inf.tgz \
    && infisical --version

# --- Init script ---
# Создаёт БД n8n и directus + отдельных пользователей при первом запуске.
# Запускается только когда PGDATA пустая (стандартное поведение postgres image).
COPY init.sh /docker-entrypoint-initdb.d/00-create-dbs.sh
RUN chmod +x /docker-entrypoint-initdb.d/00-create-dbs.sh

# --- Backup script + crontab ---
COPY backup.sh /usr/local/bin/backup.sh
RUN chmod +x /usr/local/bin/backup.sh
COPY crontab /etc/crontabs/postgres
# Backup dir + log (mount point будет перекрыт volume, но папку/лог создаём для fallback)
RUN mkdir -p /var/backups/postgres/daily /var/backups/postgres/weekly \
    && touch /var/log/backup.log \
    && chown -R postgres:postgres /var/backups/postgres /var/log/backup.log

# --- Entrypoint ---
# Оригинальный entrypoint postgres читает POSTGRES_PASSWORD, POSTGRES_DB, POSTGRES_USER из env.
# Мы инжектим их через Infisical: PG_MAIN_PASSWORD -> POSTGRES_PASSWORD,
# N8N_DB_PASSWORD и DIRECTUS_DB_PASSWORD доступны init-скрипту.
# infisical run --recursive подхватывает секреты из /db, /n8n, /directus.
# Wrapper также запускает crond в фоне для ежедневных бэкапов.

COPY entrypoint.sh /usr/local/bin/cf-entrypoint.sh
RUN chmod +x /usr/local/bin/cf-entrypoint.sh

ENTRYPOINT ["/usr/local/bin/cf-entrypoint.sh"]
CMD ["postgres"]
