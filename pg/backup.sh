#!/bin/sh
# backup.sh — pg_dump всех БД в /var/backups/postgres с ротацией.
# Запускается по crond (см. crontab).
# Формат dump: -F c (custom, compressed). Восстанавливать: pg_restore --clean -d <db> <file>.

set -eu

BACKUP_DIR="/var/backups/postgres"
DAILY_KEEP=7   # keep 7 last daily dumps
WEEKLY_KEEP=4  # keep 4 last weekly (Sunday) dumps

mkdir -p "$BACKUP_DIR/daily" "$BACKUP_DIR/weekly"

TIMESTAMP=$(date +%Y%m%d-%H%M%S)
DOW=$(date +%u)   # 1=Monday .. 7=Sunday

# Databases to backup (add more if needed)
DATABASES="n8n directus postgres"

log() {
  echo "[$(date +'%Y-%m-%d %H:%M:%S')] backup: $*" >&2
}

for DB in $DATABASES; do
  DAILY_FILE="$BACKUP_DIR/daily/${DB}-${TIMESTAMP}.dump"
  log "dumping $DB -> $DAILY_FILE"

  if pg_dump -U postgres -F c -f "$DAILY_FILE" "$DB"; then
    SIZE=$(du -h "$DAILY_FILE" | awk '{print $1}')
    log "  ok, size=$SIZE"

    # On Sundays also copy to weekly/
    if [ "$DOW" = "7" ]; then
      WEEKLY_FILE="$BACKUP_DIR/weekly/${DB}-${TIMESTAMP}.dump"
      cp "$DAILY_FILE" "$WEEKLY_FILE"
      log "  copied to weekly: $WEEKLY_FILE"
    fi
  else
    log "  FAILED for $DB"
  fi
done

# Rotate daily: keep last $DAILY_KEEP for each database
for DB in $DATABASES; do
  ls -1t "$BACKUP_DIR/daily/${DB}-"*.dump 2>/dev/null | tail -n +$((DAILY_KEEP + 1)) | while read -r OLD; do
    log "rotating daily: rm $OLD"
    rm -f "$OLD"
  done

  # Rotate weekly: keep last $WEEKLY_KEEP for each database
  ls -1t "$BACKUP_DIR/weekly/${DB}-"*.dump 2>/dev/null | tail -n +$((WEEKLY_KEEP + 1)) | while read -r OLD; do
    log "rotating weekly: rm $OLD"
    rm -f "$OLD"
  done
done

log "backup complete. Contents of $BACKUP_DIR:"
du -sh "$BACKUP_DIR"/daily "$BACKUP_DIR"/weekly >&2
