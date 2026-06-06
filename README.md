# bash-automation-scripts

A collection of production-grade Bash/Shell scripts used for Linux server automation — patching, monitoring, backups, NFS setup, and log management across Ubuntu, CentOS, and RHEL environments.

## Scripts

| Script | Description |
|--------|-------------|
| `patch-server.sh` | Automated OS patching with pre/post health checks and rollback support |
| `backup-files.sh` | Scheduled file/directory backup to S3 or local NFS with retention policy |
| `log-rotate.sh` | Custom log rotation for application logs with compression and archival |
| `health-check.sh` | Service health checker — checks CPU, memory, disk, and key processes |
| `nfs-setup.sh` | NFS server and client setup script for shared storage across EC2 instances |
| `db-backup.sh` | PostgreSQL and MySQL database dump with S3 upload and timestamp rotation |
| `ssl-renew.sh` | Automated Let's Encrypt SSL certificate renewal with Nginx reload |

## Usage

```bash
chmod +x *.sh
./patch-server.sh          # Run patch cycle
./health-check.sh          # Run health check
./backup-files.sh /var/app /backups/app  # Backup directory
```

## Environment

- Ubuntu 20.04 / 22.04, CentOS 7/8, RHEL 8
- Requires: `bash 4+`, `aws-cli` (for S3 scripts), `cron` (for scheduling)
