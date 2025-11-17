#!/usr/bin/env bash

set -euo pipefail

SOURCE_DIR="/var/log"
BACKUP_DIR="/backup/logs"
LOG_FILE="/var/log/cleanup_logs.log"
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
ARCHIVE_NAME="logs_backup_${TIMESTAMP}.tar.gz"
TMP_LIST="/tmp/old_logs_list.txt"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Starting log cleanup..." | tee -a "$LOG_FILE"

# Ensure backup directory exists
if [[ ! -d "$BACKUP_DIR" ]]; then
    mkdir -p "$BACKUP_DIR"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Created backup directory: $BACKUP_DIR" | tee -a "$LOG_FILE"
fi

# Find old logs (+7 days)
find "$SOURCE_DIR" -type f -mtime +7 > "$TMP_LIST"

if [[ ! -s "$TMP_LIST" ]]; then
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] No old log files found (older than 7 days)." | tee -a "$LOG_FILE"
    rm -f "$TMP_LIST"
    exit 0
fi

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Found $(wc -l < "$TMP_LIST") old log files to compress." | tee -a "$LOG_FILE"

# Compress old logs into a tar.gz archive
tar -czf "/tmp/${ARCHIVE_NAME}" -T "$TMP_LIST"
echo "[$(date '+%Y-%m-%d %H:%M:%S')] Logs compressed into /tmp/${ARCHIVE_NAME}" | tee -a "$LOG_FILE"

# Move archive to backup directory
mv "/tmp/${ARCHIVE_NAME}" "$BACKUP_DIR/"
echo "[$(date '+%Y-%m-%d %H:%M:%S')] Archive moved to $BACKUP_DIR" | tee -a "$LOG_FILE"

# Verify and delete originals
if [[ -f "${BACKUP_DIR}/${ARCHIVE_NAME}" ]]; then
    while IFS= read -r file; do
        if [[ -f "$file" ]]; then
            rm -f "$file"
        fi
    done < "$TMP_LIST"
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] Original old log files removed." | tee -a "$LOG_FILE"
else
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] ERROR: Archive not found; skipping deletion." | tee -a "$LOG_FILE"
    exit 1
fi

# Cleanup temp file
rm -f "$TMP_LIST"

echo "[$(date '+%Y-%m-%d %H:%M:%S')] Log cleanup completed successfully." | tee -a "$LOG_FILE"
exit 0
