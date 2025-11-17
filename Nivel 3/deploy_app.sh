#!/usr/bin/env bash

set -euo pipefail

# Load webhook variables if .env exists
if [[ -f ".env" ]]; then
    source .env
fi

REPO_URL="https://github.com/rayner-villalba-coderoad-com/clash-of-clan.git"
APP_DIR="/var/www/clash-of-clan"
LOG_FILE="/var/log/deploy.log"
TIMESTAMP=$(date +"%Y-%m-%d %H:%M:%S")
SERVICE_NAME="nginx"
WEBHOOK_URL="${WEBHOOK_URL:-}"   # optional Slack/Discord webhook

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

notify_webhook() {
  local message="$1"
  if [[ -n "$WEBHOOK_URL" ]]; then
    curl -s -X POST -H "Content-Type: application/json" \
      -d "{\"content\": \"$message\"}" "$WEBHOOK_URL" >/dev/null 2>&1 || \
      log "Failed to send webhook notification."
  fi
}

log "=== Starting deployment process ==="
notify_webhook "Test: Deployment script has started successfully on $(hostname)"

# Clone or update repository
if [[ -d "$APP_DIR/.git" ]]; then
  log "Updating existing repository in $APP_DIR..."
  cd "$APP_DIR"
  git reset --hard HEAD >> "$LOG_FILE" 2>&1
  git clean -fd >> "$LOG_FILE" 2>&1
  if git pull origin main >> "$LOG_FILE" 2>&1; then
      log "Repository updated successfully."
  else
      log "Git pull failed. Aborting deployment."
      notify_webhook "Deployment failed"
      exit 1
  fi
else
  log "Cloning repository into $APP_DIR..."
  sudo rm -rf "$APP_DIR"
  if git clone "$REPO_URL" "$APP_DIR" >> "$LOG_FILE" 2>&1; then
    log "Repository cloned successfully."
  else
    log "Git clone failed. Aborting deployment."
    notify_webhook "Deployment failed: git clone error on $(hostname)"
    exit 1
  fi
fi

# Restart service
log "Restarting service: $SERVICE_NAME"
if systemctl restart "$SERVICE_NAME"; then
  log "Service $SERVICE_NAME restarted successfully."
else
  log "Failed to restart service $SERVICE_NAME."
  notify_webhook "Deployment failed: could not restart $SERVICE_NAME on $(hostname)"
  exit 1
fi

# Optional: set permissions for the web root
sudo chown -R www-data:www-data "$APP_DIR" 2>/dev/null || true
sudo chmod -R 755 "$APP_DIR" 2>/dev/null || true

log "Deployment completed successfully at $TIMESTAMP"
notify_webhook "Deployment completed successfully on $(hostname) at $TIMESTAMP"
exit 0
