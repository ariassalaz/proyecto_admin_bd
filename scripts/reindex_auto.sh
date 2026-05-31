#!/bin/bash
# reindex_auto.sh — Reindexación automatizada
# Cron: 0 2 * * 0  (domingos a las 2 AM)

DB_HOST="127.0.0.1"
DB_NAME="mi_app"
PGPASSWORD="Super_b2110c34b24a"
export PGPASSWORD

THRESHOLD_REORG=30
THRESHOLD_REBUILD=50
LOG_DIR="/var/log/dbmaintenance"
LOG_FILE="$LOG_DIR/reindex_$(date +%Y%m%d).log"

mkdir -p $LOG_DIR
echo "========================================" >> $LOG_FILE
echo "INICIO REINDEXACIÓN: $(date)" >> $LOG_FILE

psql -h $DB_HOST -U postgres -d $DB_NAME \
  -c "CREATE EXTENSION IF NOT EXISTS pgstattuple;" >> $LOG_FILE 2>&1

psql -h $DB_HOST -U postgres -d $DB_NAME -t -A -F'|' -c "
  SELECT n.nspname, i.relname, t.relname,
    round((s.dead_tuple_percent + s.free_percent)::numeric, 2)
  FROM pg_index ix
  JOIN pg_class i ON i.oid = ix.indexrelid
  JOIN pg_class t ON t.oid = ix.indrelid
  JOIN pg_namespace n ON n.oid = i.relnamespace
  CROSS JOIN LATERAL pgstattuple(i.oid) s
  WHERE (s.dead_tuple_percent + s.free_percent) > $THRESHOLD_REORG
  ORDER BY 4 DESC;" | while IFS='|' read schema idx tbl frag; do

  frag_int=${frag%.*}
  if [ "$frag_int" -gt "$THRESHOLD_REBUILD" ]; then
    echo "[RECONSTRUIR] $schema.$idx — ${frag}%" >> $LOG_FILE
    psql -h $DB_HOST -U postgres -d $DB_NAME \
      -c "REINDEX INDEX CONCURRENTLY $schema.$idx;" >> $LOG_FILE 2>&1
  elif [ "$frag_int" -gt "$THRESHOLD_REORG" ]; then
    echo "[REORGANIZAR] $schema.$idx — ${frag}%" >> $LOG_FILE
    psql -h $DB_HOST -U postgres -d $DB_NAME \
      -c "REINDEX INDEX CONCURRENTLY $schema.$idx;" >> $LOG_FILE 2>&1
  fi
done

echo "FIN REINDEXACIÓN: $(date)" >> $LOG_FILE
psql -h $DB_HOST -U postgres -d $DB_NAME \
  -c "ANALYZE VERBOSE;" >> $LOG_FILE 2>&1
echo "========================================" >> $LOG_FILE