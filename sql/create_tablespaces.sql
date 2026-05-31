-- Crear tablespaces
CREATE TABLESPACE tbs_datos_principal LOCATION '/data1/pg_data';
CREATE TABLESPACE tbs_indices         LOCATION '/data3/indices';
CREATE TABLESPACE tbs_logs_wal        LOCATION '/data1/pg_wal';
CREATE TABLESPACE tbs_historico       LOCATION '/data2/historico';
CREATE TABLESPACE tbs_backup          LOCATION '/data2/backup';