#!/bin/bash
# backup-files.sh — Backup directories to S3 or local NFS with retention policy

set -euo pipefail

SOURCE_DIR="${1:-/var/app}"
DEST_DIR="${2:-/backups}"
S3_BUCKET="${S3_BUCKET:-}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="backup_$(basename "$SOURCE_DIR")_${TIMESTAMP}.tar.gz"
LOG_FILE="/var/log/backup-$(date +%Y%m%d).log"

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log "Starting backup: $SOURCE_DIR → $DEST_DIR/$BACKUP_NAME"

mkdir -p "$DEST_DIR"
tar -czf "$DEST_DIR/$BACKUP_NAME" -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")"
log "Archive created: $DEST_DIR/$BACKUP_NAME ($(du -sh "$DEST_DIR/$BACKUP_NAME" | cut -f1))"

# Upload to S3 if configured
if [ -n "$S3_BUCKET" ]; then
  aws s3 cp "$DEST_DIR/$BACKUP_NAME" "s3://$S3_BUCKET/backups/$BACKUP_NAME" >> "$LOG_FILE" 2>&1
  log "Uploaded to s3://$S3_BUCKET/backups/$BACKUP_NAME"
fi

# Cleanup old backups
log "Removing backups older than $RETENTION_DAYS days..."
find "$DEST_DIR" -name "backup_$(basename "$SOURCE_DIR")_*.tar.gz" -mtime +$RETENTION_DAYS -delete
log "Cleanup done. Backup complete."
