-- Crear base de datos
CREATE DATABASE mi_app;

-- Crear usuario de replicación
CREATE USER replicator WITH REPLICATION ENCRYPTED PASSWORD 'Repl_ba292e749fcf';

-- Instalar extensiones
CREATE EXTENSION IF NOT EXISTS pgaudit;
CREATE EXTENSION IF NOT EXISTS pgstattuple;
CREATE EXTENSION IF NOT EXISTS pg_stat_statements;