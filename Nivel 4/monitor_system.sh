#!/usr/bin/env bash

set -euo pipefail

# Colors
RED="\e[31m"
GREEN="\e[32m"
RESET="\e[0m"

# Log files
ALERT_LOG="/var/log/alerts.log"
DATE=$(date +"%Y%m%d")
METRICS_LOG="/var/log/metrics_$DATE.log"

# Email and webhook
ADMIN_EMAIL="joackagui0408@gmail.com"
WEBHOOK_URL="${WEBHOOK_URL:-}"

timestamp() {
  date +"%Y-%m-%d %H:%M:%S"
}

log() {
  echo "[$(timestamp)] $1" | tee -a "$METRICS_LOG"
}

notify_email() {
  local subject="$1"
  local body="$2"
  echo "$body" | mail -s "$subject" "$ADMIN_EMAIL"
}

notify_webhook() {
  local message="$1"
  if [[ -n "$WEBHOOK_URL" ]]; then
    curl -s -X POST -H "Content-Type: application/json" \
      -d "{\"content\": \"$message\"}" "$WEBHOOK_URL" >/dev/null 2>&1 || \
      echo "[$(timestamp)] WARN: Failed to send webhook." >> "$ALERT_LOG"
  fi
}

alert() {
  local metric="$1"
  local value="$2"

  local msg="ALERT: $metric usage is at $value%"

  # Red alert on screen
  echo -e "${RED}$msg${RESET}"

  # Save alert
  echo "[$(timestamp)] $msg" >> "$ALERT_LOG"

  # Email
  notify_email "System Alert: $metric" "$msg"

  # Webhook
  notify_webhook "$msg"
}

# 1. CPU Usage

CPU_USAGE=$(top -bn1 | grep "Cpu(s)" | awk '{print 100 - $8}')
CPU_USAGE_INT=${CPU_USAGE%.*}

if (( CPU_USAGE_INT > 80 )); then
  alert "CPU" "$CPU_USAGE_INT"
else
  echo -e "${GREEN}CPU OK: ${CPU_USAGE_INT}%${RESET}"
fi

log "CPU: ${CPU_USAGE_INT}%"

# 2. RAM Usage

MEM_USED=$(free | awk '/Mem/ {printf("%.0f"), $3/$2 * 100}')
if (( MEM_USED > 80 )); then
  alert "RAM" "$MEM_USED"
else
  echo -e "${GREEN}RAM OK: ${MEM_USED}%${RESET}"
fi

log "RAM: ${MEM_USED}%"

# 3. Disk Usage

DISK_USED=$(df / | tail -1 | awk '{print $5}' | tr -d '%')
if (( DISK_USED > 80 )); then
  alert "Disk" "$DISK_USED"
else
  echo -e "${GREEN}Disk OK: ${DISK_USED}%${RESET}"
fi

log "Disk: ${DISK_USED}%"

echo -e "\nMonitoring complete. Results saved in $METRICS_LOG"
