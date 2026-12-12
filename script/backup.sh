#!/bin/bash
PROJECT_DIR="$HOME/uas-wsoj"
BACKUP_DIR="$PROJECT_DIR/backup"
LOG_FILE="$PROJECT_DIR/logs/backup.log"
STAMP=$(date "+%Y-%m-%d_%H-%M-%S")
NOW=$(date "+%Y-%m-%d %H:%M:%S")
ARCHIVE="$BACKUP_DIR/portal_backup_${STAMP}.tar.gz"

mkdir -p "$BACKUP_DIR" "$(dirname "$LOG_FILE")"

if tar -czf "$ARCHIVE" -C "$PROJECT_DIR" data scripts web logs 2>>"$LOG_FILE"; then
    SIZE=$(du -h "$ARCHIVE" | cut -f1)
    echo "[$NOW] SUCCESS: Backup tersimpan di $ARCHIVE ($SIZE)" >> "$LOG_FILE"
    find "$BACKUP_DIR" -name "portal_backup_*.tar.gz" -type f -mtime +7 -delete
else
    echo "[$NOW] ERROR: Gagal membuat arsip backup" >> "$LOG_FILE"
    exit 1
fi
