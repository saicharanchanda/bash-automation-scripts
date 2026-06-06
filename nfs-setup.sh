#!/bin/bash
# nfs-setup.sh — NFS server/client setup for shared storage (EC2 / bare metal)
# Usage: ./nfs-setup.sh server <export-dir>
#        ./nfs-setup.sh client <server-ip> <export-dir> <mount-point>

set -euo pipefail

MODE="${1:-}"
log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"; }

setup_server() {
  EXPORT_DIR="${1:-/mnt/nfs_share}"
  log "Setting up NFS server. Export dir: $EXPORT_DIR"

  apt-get install -y nfs-kernel-server 2>/dev/null || yum install -y nfs-utils 2>/dev/null

  mkdir -p "$EXPORT_DIR"
  chown -R nobody:nogroup "$EXPORT_DIR" 2>/dev/null || chown -R nfsnobody:nfsnobody "$EXPORT_DIR"
  chmod 777 "$EXPORT_DIR"

  SUBNET="${NFS_SUBNET:-10.0.0.0/8}"
  echo "$EXPORT_DIR $SUBNET(rw,sync,no_subtree_check,no_root_squash)" >> /etc/exports

  exportfs -ra
  systemctl enable --now nfs-kernel-server 2>/dev/null || systemctl enable --now nfs-server
  log "NFS server ready. Export: $EXPORT_DIR for $SUBNET"
}

setup_client() {
  SERVER_IP="${1:?Usage: $0 client <server-ip> <export-dir> <mount-point>}"
  EXPORT_DIR="${2:-/mnt/nfs_share}"
  MOUNT_POINT="${3:-/mnt/nfs_client}"
  log "Mounting NFS: $SERVER_IP:$EXPORT_DIR → $MOUNT_POINT"

  apt-get install -y nfs-common 2>/dev/null || yum install -y nfs-utils 2>/dev/null

  mkdir -p "$MOUNT_POINT"
  mount -t nfs "$SERVER_IP:$EXPORT_DIR" "$MOUNT_POINT"

  # Persist in fstab
  FSTAB_ENTRY="$SERVER_IP:$EXPORT_DIR $MOUNT_POINT nfs defaults,_netdev 0 0"
  grep -qF "$FSTAB_ENTRY" /etc/fstab || echo "$FSTAB_ENTRY" >> /etc/fstab
  log "NFS mount successful. Entry added to /etc/fstab."
}

case "$MODE" in
  server) setup_server "${2:-}" ;;
  client) setup_client "${2:-}" "${3:-}" "${4:-}" ;;
  *) echo "Usage: $0 {server <export-dir>|client <server-ip> <export-dir> <mount-point>}"; exit 1 ;;
esac
