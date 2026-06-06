#!/bin/bash
# log-rotate.sh — Compress and archive application logs with retention

set -euo pipefail

LOG_DIR="${1:-/var/log/app}"
ARCHIVE_DIR="${2:-/var/log/app/archive}"
RETENTION_DAYS="${RETENTION_DAYS:-14}"
MAX_SIZE_MB="${MAX_SIZE_MB:-100}"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"; }

mkdir -p "$ARCHIVE_DIR"

log "Rotating logs in $LOG_DIR (max size: ${MAX_SIZE_MB}MB, retention: ${RETENTION_DAYS}d)"

find "$LOG_DIR" -maxdepth 1 -name "*.log" | while read -r logfile; do
  SIZE_MB=$(du -m "$logfile" | cut -f1)
  if [ "$SIZE_MB" -ge "$MAX_SIZE_MB" ]; then
    ARCHIVED="${ARCHIVE_DIR}/$(basename "$logfile" .log)_$(date +%Y%m%d_%H%M%S).log.gz"
    gzip -c "$logfile" > "$ARCHIVED"
    > "$logfile"  # truncate original
    log "Rotated: $(basename "$logfile") (${SIZE_MB}MB) → $ARCHIVED"
  fi
done

# Remove archives older than retention
DELETED=$(find "$ARCHIVE_DIR" -name "*.log.gz" -mtime +$RETENTION_DAYS -delete -print | wc -l)
log "Deleted $DELETED old archives (>${RETENTION_DAYS} days). Done."
