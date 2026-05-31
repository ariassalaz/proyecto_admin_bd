-- Tabla usuarios
CREATE TABLE usuarios (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100),
    email VARCHAR(150) UNIQUE,
    creado_at TIMESTAMP DEFAULT NOW()
) TABLESPACE tbs_datos_principal;

-- Índices
CREATE INDEX idx_usuarios_email  ON usuarios(email)  TABLESPACE tbs_indices;
CREATE INDEX idx_usuarios_nombre ON usuarios(nombre) TABLESPACE tbs_indices;

-- Tabla transacciones particionada por mes
CREATE TABLE transacciones (
  id                BIGSERIAL,
  usuario_id        INT NOT NULL,
  monto             DECIMAL(12,2) NOT NULL,
  tipo              VARCHAR(50),
  fecha_transaccion DATE NOT NULL,
  descripcion       TEXT
) PARTITION BY RANGE (fecha_transaccion)
  TABLESPACE tbs_datos_principal;

CREATE TABLE transacciones_2026_01 PARTITION OF transacciones
  FOR VALUES FROM ('2026-01-01') TO ('2026-02-01') TABLESPACE tbs_datos_principal;
CREATE TABLE transacciones_2026_02 PARTITION OF transacciones
  FOR VALUES FROM ('2026-02-01') TO ('2026-03-01') TABLESPACE tbs_datos_principal;
CREATE TABLE transacciones_2026_03 PARTITION OF transacciones
  FOR VALUES FROM ('2026-03-01') TO ('2026-04-01') TABLESPACE tbs_datos_principal;
CREATE TABLE transacciones_2026_04 PARTITION OF transacciones
  FOR VALUES FROM ('2026-04-01') TO ('2026-05-01') TABLESPACE tbs_datos_principal;

-- Índices en particiones
CREATE INDEX idx_tx_2026_01_fecha ON transacciones_2026_01(fecha_transaccion) TABLESPACE tbs_indices;
CREATE INDEX idx_tx_2026_02_fecha ON transacciones_2026_02(fecha_transaccion) TABLESPACE tbs_indices;
CREATE INDEX idx_tx_2026_03_fecha ON transacciones_2026_03(fecha_transaccion) TABLESPACE tbs_indices;
CREATE INDEX idx_tx_2026_04_fecha ON transacciones_2026_04(fecha_transaccion) TABLESPACE tbs_indices;

-- Datos de prueba
INSERT INTO usuarios (nombre, email)
SELECT 'Usuario_' || i, 'usuario_' || i || '@ejemplo.com'
FROM generate_series(1, 10000) AS i;

INSERT INTO transacciones (usuario_id, monto, tipo, fecha_transaccion, descripcion)
SELECT
  (random() * 9999 + 1)::int,
  (random() * 10000)::decimal(12,2),
  (ARRAY['compra','venta','transferencia','pago'])[ceil(random()*4)::int],
  DATE '2026-01-01' + (random() * 119)::int,
  'Transacción automática ' || i
FROM generate_series(1, 100000) AS i;