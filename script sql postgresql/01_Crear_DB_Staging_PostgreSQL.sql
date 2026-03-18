-- ============================================================
-- SCRIPT 01: CREAR ESQUEMAS EN BD STAGING - POSTGRESQL
-- Base de Datos: jardineria_staging
-- Propósito: Base intermedia entre OLTP y Data Mart
-- Nota: La BD jardineria_staging ya debe existir (creada manualmente)
-- ============================================================

-- Conectarse a jardineria_staging antes de ejecutar este script

-- ============================================================
-- 1) CREAR ESQUEMAS
-- ============================================================

CREATE SCHEMA IF NOT EXISTS stg;
CREATE SCHEMA IF NOT EXISTS util;

-- ============================================================
-- 2) TABLA DE AUDITORÍA (LOG DE CARGAS)
-- ============================================================

DROP TABLE IF EXISTS util.log_carga;

CREATE TABLE util.log_carga (
    log_id        SERIAL PRIMARY KEY,
    tabla_destino VARCHAR(100) NOT NULL,
    fecha_inicio  TIMESTAMP NOT NULL DEFAULT NOW(),
    fecha_fin     TIMESTAMP NULL,
    registros_cargados INT NULL,
    estado        VARCHAR(20) NOT NULL DEFAULT 'En Proceso',
    mensaje_error VARCHAR(500) NULL,
    usuario_carga VARCHAR(100) NOT NULL DEFAULT CURRENT_USER
);

-- ============================================================
-- 3) TABLA DE CONFIGURACIÓN
-- ============================================================

DROP TABLE IF EXISTS util.configuracion;

CREATE TABLE util.configuracion (
    config_id           SERIAL PRIMARY KEY,
    parametro           VARCHAR(100) NOT NULL UNIQUE,
    valor               VARCHAR(500) NOT NULL,
    descripcion         VARCHAR(500) NULL,
    fecha_actualizacion TIMESTAMP NOT NULL DEFAULT NOW()
);

INSERT INTO util.configuracion (parametro, valor, descripcion) VALUES
('DB_Origen',              'jardineria',  'Base de datos origen OLTP'),
('Servidor_Origen',        'localhost',   'Servidor de base de datos origen'),
('UltimaCargaCompleta',    '1900-01-01',  'Fecha de última carga completa'),
('UltimaCargaIncremental', '1900-01-01',  'Fecha de última carga incremental'),
('TipoCarga',              'FULL',        'Tipo de carga: FULL o INCREMENTAL');

-- ============================================================
-- 4) ÍNDICE EN LOG DE CARGA
-- ============================================================

CREATE INDEX IF NOT EXISTS ix_log_carga_fecha ON util.log_carga(fecha_inicio DESC);

-- ============================================================
-- 5) VERIFICACIÓN
-- ============================================================

SELECT schema_name AS esquema
FROM information_schema.schemata
WHERE schema_name IN ('stg', 'util')
ORDER BY schema_name;

SELECT table_schema AS esquema, table_name AS tabla
FROM information_schema.tables
WHERE table_schema = 'util'
ORDER BY table_name;


CREATE INDEX IF NOT EXISTS ix_log_carga_fecha ON util.log_carga(fecha_inicio DESC);
