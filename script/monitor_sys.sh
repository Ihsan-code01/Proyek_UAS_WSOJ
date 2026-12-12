#!/bin/bash
LOG_FILE="$HOME/uas-wsoj/logs/sysmonitor.log"
TS=$(date "+%Y-%m-%d %H:%M:%S")
APACHE_STAT=$(systemctl is-active apache2 2>/dev//null || echo "unknown")
DISK_ROOT=$(df -h / | awk 'NR==2 {print $5 " used (" $3 "/" $2 ")"}')
MEM_INFO=$(free -h | awk '/^Mem:/ {print $3 "/" $2 " used"}')
LOAD_AVG=$(uptime | awk -F'load average:' '{print $2}' | xargs)

echo "[$TS] apache=$APACHE_STAT | disk=$DISK_ROOT | mem=$MEM_INFO | load=$LOAD_AVG" >> "$LOG_FILE"
