#!/bin/bash
# db-backup.sh — PostgreSQL / MySQL dump with S3 upload and rotation

set -euo pipefail

DB_TYPE="${DB_TYPE:-postgres}"   # postgres or mysql
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
DB_NAME="${DB_NAME:?Set DB_NAME}"
DB_USER="${DB_USER:?Set DB_USER}"
DB_PASS="${DB_PASS:-}"
S3_BUCKET="${S3_BUCKET:-}"
BACKUP_DIR="${BACKUP_DIR:-/var/backups/db}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
DUMP_FILE="$BACKUP_DIR/${DB_NAME}_${TIMESTAMP}.sql.gz"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"; }

mkdir -p "$BACKUP_DIR"
log "Starting $DB_TYPE backup: $DB_NAME"

if [ "$DB_TYPE" = "postgres" ]; then
  PGPASSWORD="$DB_PASS" pg_dump -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" "$DB_NAME" | gzip > "$DUMP_FILE"
elif [ "$DB_TYPE" = "mysql" ]; then
  mysqldump -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USER" -p"$DB_PASS" "$DB_NAME" | gzip > "$DUMP_FILE"
else
  log "ERROR: Unknown DB_TYPE '$DB_TYPE'. Use 'postgres' or 'mysql'."
  exit 1
fi

SIZE=$(du -sh "$DUMP_FILE" | cut -f1)
log "Dump created: $DUMP_FILE ($SIZE)"

if [ -n "$S3_BUCKET" ]; then
  aws s3 cp "$DUMP_FILE" "s3://$S3_BUCKET/db-backups/$(basename "$DUMP_FILE")"
  log "Uploaded to s3://$S3_BUCKET/db-backups/"
fi

find "$BACKUP_DIR" -name "${DB_NAME}_*.sql.gz" -mtime +$RETENTION_DAYS -delete
log "Retention cleanup done (>${RETENTION_DAYS} days removed). Backup complete."
