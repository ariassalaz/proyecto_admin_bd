#!/bin/bash
# backup_auto.sh — Backup automatizado PostgreSQL 16
# Cron: 0 2 * * 0  (domingos a las 2 AM)

DB_HOST="127.0.0.1"
PGPASSWORD="Super_b2110c34b24a"
export PGPASSWORD

BACKUP_DIR="/data2/backup"
DATE=$(date +%Y%m%d_%H%M%S)
LOG_FILE="/var/log/backup_$DATE.log"
RETENTION_DAYS=30

echo "=== BACKUP INICIO: $DATE ===" >> $LOG_FILE
mkdir -p $BACKUP_DIR/$DATE

pg_basebackup -h $DB_HOST -U postgres \
  -D $BACKUP_DIR/$DATE -Ft -z -P \
  -X fetch --checkpoint=fast >> $LOG_FILE 2>&1

if [ $? -eq 0 ]; then
  SIZE=$(du -sh $BACKUP_DIR/$DATE | cut -f1)
  echo "[OK] Backup completado: $DATE — Tamaño: $SIZE" >> $LOG_FILE
else
  echo "[ERROR] Backup FALLÓ: $DATE" >> $LOG_FILE
fi

pg_dump -h $DB_HOST -U postgres -Fc -Z 9 \
  -f $BACKUP_DIR/$DATE/mi_app_dump.dump mi_app >> $LOG_FILE 2>&1
echo "[OK] pg_dump mi_app completado" >> $LOG_FILE

find $BACKUP_DIR -maxdepth 1 -type d -mtime +$RETENTION_DAYS -exec rm -rf {} \;
echo "=== BACKUP FIN: $(date) ===" >> $LOG_FILE