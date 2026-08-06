# cf-n8n — n8n workflow engine + Infisical CLI
# Читает N8N_ENCRYPTION_KEY, N8N_DB_PASSWORD из Infisical.

FROM n8nio/n8n:2.33.3

USER root

# --- Infisical CLI ---
# n8n:latest — hardened Alpine, apk удалён. Используем wget + tar.
ARG INFISICAL_VERSION=0.41.90
RUN wget -q -O /tmp/inf.tgz "https://github.com/Infisical/infisical/releases/download/infisical-cli%2Fv${INFISICAL_VERSION}/infisical_${INFISICAL_VERSION}_linux_amd64.tar.gz" \
    && tar -xzf /tmp/inf.tgz -C /usr/local/bin infisical \
    && chmod +x /usr/local/bin/infisical \
    && rm /tmp/inf.tgz \
    && infisical --version

# --- Wrapper entrypoint ---
COPY entrypoint.sh /usr/local/bin/cf-entrypoint.sh
RUN chmod +x /usr/local/bin/cf-entrypoint.sh

USER node

ENTRYPOINT ["/usr/local/bin/cf-entrypoint.sh"]

# ВАЖНО: здесь должна быть SUB-КОМАНДА n8n, а не имя бинаря.
# cf-entrypoint.sh делает `exec /docker-entrypoint.sh "$@"`, а штатный
# docker-entrypoint.sh образа n8nio/n8n делает `exec n8n "$@"`.
# При CMD ["n8n"] получалось `n8n n8n` -> Error: Command "n8n" not found.
CMD ["start"]
