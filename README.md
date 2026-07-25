# angstrem-cf-images

Wrapper Docker images for Angstrem coding-factory:
- `pg/` — PostgreSQL 16 + Infisical CLI (shared: n8n + directus DBs)
- `n8n/` — n8n + Infisical CLI
- `directus/` — Directus 11 + Infisical CLI

Каждый образ на старте:
1. Логинится в Infisical по `INFISICAL_CLIENT_ID` / `INFISICAL_CLIENT_SECRET`.
2. Экспортирует секреты из нужных папок через `infisical export --format=dotenv`.
3. Мапит на переменные upstream-образа.
4. Передаёт управление оригинальному entrypoint.

## Обязательные ENV для всех трёх контейнеров

- `INFISICAL_CLIENT_ID` — Client ID identity `runtime-coding-factory`
- `INFISICAL_CLIENT_SECRET` — Client Secret той же identity
- `INFISICAL_PROJECT_ID` — projectId `angstrem-coding-factory`
- `INFISICAL_DOMAIN` — `https://ids7-opc8-tj2s.gw-1a.dockhost.net`

Всё остальное — из Infisical.

## Опциональные ENV

- `CF_PG_HOST` (для n8n/directus) — dns-имя PG-контейнера, default `cf-pg-shared`.
- `CF_PG_PORT` — default `5432`.
- Для n8n: `N8N_HOST`, `WEBHOOK_URL` — если хочется переопределить домены.
- Для directus: `PUBLIC_URL`.

## Build в Dockhost

Каждый образ билдится через `dockhost repository build <name> -p angstrem-coding-factory` с указанием Dockerfile path (`pg/Dockerfile`, `n8n/Dockerfile`, `directus/Dockerfile`).
