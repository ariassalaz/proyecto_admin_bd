#!/bin/bash
# monitor_storage.sh — Monitoreo diario de almacenamiento
# Cron: 0 7 * * *  (diario a las 7 AM)

LOG=/var/log/pg_storage_$(date +%Y%m%d).log
UMBRAL=85

echo "=== REPORTE ALMACENAMIENTO $(date) ===" >> $LOG

echo "--- Uso de discos ---" >> $LOG
df -h / >> $LOG

echo "--- Tamaño de bases de datos ---" >> $LOG
PGPASSWORD="Super_b2110c34b24a" psql -h 127.0.0.1 -U postgres -c \
  "SELECT datname, pg_size_pretty(pg_database_size(datname)) AS tamaño
   FROM pg_database ORDER BY pg_database_size(datname) DESC;" >> $LOG

echo "--- Top 5 tablas más grandes ---" >> $LOG
PGPASSWORD="Super_b2110c34b24a" psql -h 127.0.0.1 -U postgres -d mi_app -c \
  "SELECT relname, pg_size_pretty(pg_total_relation_size(oid)) AS tamaño
   FROM pg_class WHERE relkind='r'
   ORDER BY pg_total_relation_size(oid) DESC LIMIT 5;" >> $LOG

echo "--- Estado de replicación ---" >> $LOG
PGPASSWORD="Super_b2110c34b24a" psql -h 127.0.0.1 -U postgres -c \
  "SELECT client_addr, state, sent_lsn, replay_lsn
   FROM pg_stat_replication;" >> $LOG

echo "--- Tablespaces ---" >> $LOG
PGPASSWORD="Super_b2110c34b24a" psql -h 127.0.0.1 -U postgres -c \
  "SELECT spcname, pg_size_pretty(pg_tablespace_size(spcname)) AS tamaño
   FROM pg_tablespace;" >> $LOG

USO=$(df / | awk 'NR==2 {print $5}' | tr -d '%')
if [ "$USO" -gt "$UMBRAL" ]; then
  echo "*** ALERTA: Disco al ${USO}% ***" >> $LOG
fi

echo "=== FIN REPORTE ===" >> $LOG