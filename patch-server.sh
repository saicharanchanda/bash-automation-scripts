#!/bin/bash
# patch-server.sh — Automated OS patching with health checks
# Supports Ubuntu/Debian and CentOS/RHEL

set -euo pipefail

LOG_FILE="/var/log/patch-$(date +%Y%m%d).log"
NOTIFY_EMAIL="${NOTIFY_EMAIL:-}"

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

health_check() {
  log "--- Running pre-patch health check ---"
  CPU=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d. -f1)
  MEM=$(free | awk '/Mem/{printf("%.0f"), $3/$2*100}')
  DISK=$(df / | awk 'NR==2{print $5}' | tr -d '%')
  log "CPU: ${CPU}% | MEM: ${MEM}% | DISK: ${DISK}%"
  if [ "$DISK" -gt 85 ]; then
    log "ERROR: Disk usage above 85%. Aborting patch."
    exit 1
  fi
}

patch_ubuntu() {
  log "Detected Ubuntu/Debian. Running apt update..."
  apt-get update -y >> "$LOG_FILE" 2>&1
  apt-get upgrade -y >> "$LOG_FILE" 2>&1
  apt-get autoremove -y >> "$LOG_FILE" 2>&1
}

patch_rhel() {
  log "Detected CentOS/RHEL. Running yum update..."
  yum update -y >> "$LOG_FILE" 2>&1
  yum autoremove -y >> "$LOG_FILE" 2>&1
}

main() {
  log "===== Patch cycle started ====="
  health_check

  if [ -f /etc/debian_version ]; then
    patch_ubuntu
  elif [ -f /etc/redhat-release ]; then
    patch_rhel
  else
    log "ERROR: Unsupported OS."
    exit 1
  fi

  log "===== Patch cycle completed successfully ====="

  if [ -n "$NOTIFY_EMAIL" ]; then
    mail -s "Patch complete: $(hostname)" "$NOTIFY_EMAIL" < "$LOG_FILE"
  fi
}

main
