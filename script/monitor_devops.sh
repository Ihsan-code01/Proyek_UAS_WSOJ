#!/bin/bash

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$REPO_DIR/logs"
MONITOR_LOG="$LOG_DIR/devops_monitor_$(date +%F).log"

mkdir -p "$LOG_DIR"

WAKTU=$(date '+%Y-%m-%d %H:%M:%S')
LOAD_AVG=$(uptime | awk -F'load average:' '{print $2}' | xargs)
MEM_INFO=$(free -h | awk '/Mem:/ {print "Used: " $3 " / Total: " $2}')
DISK_INFO=$(df -h / | awk 'NR==2 {print "Used: " $3 "/" $2 " (" $5 ")"}')
APACHE_STATE=$(systemctl is-active apache2 2>/dev/null || echo "unknown")
CRON_STATE=$(systemctl is-active cron 2>/dev/null || echo "unknown")

{
  echo "=========================================="
  echo "Waktu        : $WAKTU"
  echo "Load Average : $LOAD_AVG"
  echo "Memori       : $MEM_INFO"
  echo "Storage (/)  : $DISK_INFO"
  echo "Apache2      : $APACHE_STATE"
  echo "Cron         : $CRON_STATE"
} >> "$MONITOR_LOG"
