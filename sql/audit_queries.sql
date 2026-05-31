-- Verificar configuración de auditoría
SHOW pgaudit.log;
SHOW shared_preload_libraries;

-- Consultas de monitoreo del cluster
SELECT client_addr, state, sync_state, sent_lsn, replay_lsn,
       (sent_lsn - replay_lsn) AS lag_bytes
FROM pg_stat_replication;

-- TPS
SELECT datname, xact_commit, xact_rollback,
       xact_commit + xact_rollback AS total_tx
FROM pg_stat_database WHERE datname = 'mi_app';

-- Conexiones activas
SELECT count(*) AS activas,
       (SELECT setting::int FROM pg_settings WHERE name='max_connections') AS max,
       round(count(*)*100.0/(SELECT setting::int FROM pg_settings WHERE name='max_connections'),2) AS pct
FROM pg_stat_activity;

-- Top queries por tiempo
SELECT query, calls, round(mean_exec_time::numeric,2) AS avg_ms
FROM pg_stat_statements
ORDER BY mean_exec_time DESC LIMIT 5;

-- Uso de tablespaces
SELECT spcname, pg_size_pretty(pg_tablespace_size(spcname))
FROM pg_tablespace;

-- Tamaño de bases de datos
SELECT datname, pg_size_pretty(pg_database_size(datname))
FROM pg_database ORDER BY pg_database_size(datname) DESC;

-- Partition pruning (verificar que solo escanea 1 partición)
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*), SUM(monto), tipo
FROM transacciones
WHERE fecha_transaccion >= '2026-01-01'
  AND fecha_transaccion < '2026-02-01'
GROUP BY tipo;