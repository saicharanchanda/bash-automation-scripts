#!/bin/bash
# health-check.sh — System and service health checker

set -euo pipefail

THRESHOLD_CPU=85
THRESHOLD_MEM=90
THRESHOLD_DISK=85
SERVICES=("nginx" "docker" "postgresql")
LOG_FILE="/var/log/health-check-$(date +%Y%m%d).log"
EXIT_CODE=0

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"; }
warn() { log "WARN: $1"; EXIT_CODE=1; }
ok()   { log "OK:   $1"; }

check_cpu() {
  CPU=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d. -f1)
  [ "$CPU" -gt "$THRESHOLD_CPU" ] && warn "CPU usage high: ${CPU}%" || ok "CPU: ${CPU}%"
}

check_memory() {
  MEM=$(free | awk '/Mem/{printf("%.0f"), $3/$2*100}')
  [ "$MEM" -gt "$THRESHOLD_MEM" ] && warn "Memory usage high: ${MEM}%" || ok "Memory: ${MEM}%"
}

check_disk() {
  while IFS= read -r line; do
    USAGE=$(echo "$line" | awk '{print $5}' | tr -d '%')
    MOUNT=$(echo "$line" | awk '{print $6}')
    [ "$USAGE" -gt "$THRESHOLD_DISK" ] && warn "Disk ${MOUNT}: ${USAGE}%" || ok "Disk ${MOUNT}: ${USAGE}%"
  done < <(df -h | tail -n +2)
}

check_services() {
  for svc in "${SERVICES[@]}"; do
    if systemctl is-active --quiet "$svc" 2>/dev/null; then
      ok "Service $svc: running"
    else
      warn "Service $svc: NOT running"
    fi
  done
}

log "===== Health Check: $(hostname) ====="
check_cpu
check_memory
check_disk
check_services
log "===== Done. Exit code: $EXIT_CODE ====="
exit $EXIT_CODE
