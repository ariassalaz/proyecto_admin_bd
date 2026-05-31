#!/bin/bash
# cleanup_logs.sh — Limpieza automática de logs
# Cron: 0 3 * * *  (diario a las 3 AM)

LOG_FILE="/var/log/cleanup_$(date +%Y%m%d).log"
echo "=== LIMPIEZA LOGS $(date) ===" >> $LOG_FILE

find /var/log/postgresql/ -name '*.log'       -mtime +90  -delete 2>/dev/null
find /var/log/postgresql/ -name '*.log.gz'    -mtime +180 -delete 2>/dev/null
find /var/log/ -name 'pg_storage_*.log'       -mtime +30  -delete 2>/dev/null
find /var/log/dbmaintenance/ -name '*.log'    -mtime +60  -delete 2>/dev/null
find /var/log/ -name 'backup_*.log'           -mtime +30  -delete 2>/dev/null

echo "=== FIN LIMPIEZA $(date) ===" >> $LOG_FILE