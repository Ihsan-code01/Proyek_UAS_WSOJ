#!/bin/bash

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKUP_DIR="$REPO_DIR/backup_devops/$(date +%F)"

mkdir -p "$BACKUP_DIR"

tar -czf "$BACKUP_DIR/repo_script_$(date +%H%M%S).tar.gz" -C "$REPO_DIR" script index.html .gitignore
[ -d "$REPO_DIR/data" ] && tar -czf "$BACKUP_DIR/data_clean_$(date +%H%M%S).tar.gz" -C "$REPO_DIR" data
[ -d "$REPO_DIR/logs" ] && tar -czf "$BACKUP_DIR/logs_$(date +%H%M%S).tar.gz" -C "$REPO_DIR" logs

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Backup DevOps selesai di $BACKUP_DIR" >> "$REPO_DIR/logs/devops_backup.log"
