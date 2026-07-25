# cf-directus — Directus 11 + Infisical CLI
# Читает DIRECTUS_KEY/SECRET/ADMIN_* + DIRECTUS_DB_PASSWORD из Infisical.

FROM directus/directus:latest

USER root

# --- Infisical CLI ---
ARG INFISICAL_VERSION=0.43.114
RUN apk add --no-cache curl bash ca-certificates \
    && curl -sSL "https://github.com/Infisical/infisical/releases/download/infisical-cli%2Fv${INFISICAL_VERSION}/infisical_${INFISICAL_VERSION}_linux_amd64.tar.gz" \
       -o /tmp/inf.tgz \
    && tar -xzf /tmp/inf.tgz -C /usr/local/bin infisical \
    && chmod +x /usr/local/bin/infisical \
    && rm /tmp/inf.tgz \
    && infisical --version

COPY entrypoint.sh /usr/local/bin/cf-entrypoint.sh
RUN chmod +x /usr/local/bin/cf-entrypoint.sh

USER node

ENTRYPOINT ["/usr/local/bin/cf-entrypoint.sh"]
CMD ["node", "/directus/cli.js", "start"]
