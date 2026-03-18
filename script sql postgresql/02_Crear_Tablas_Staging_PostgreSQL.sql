-- ============================================================
-- SCRIPT 02: CREAR TABLAS STAGING - POSTGRESQL
-- Base de Datos: jardineria_staging
-- Propósito: Tablas intermedias para proceso ETL
-- ============================================================

-- ============================================================
-- 1) STG_Oficina
-- ============================================================

DROP TABLE IF EXISTS stg.stg_oficina;

CREATE TABLE stg.stg_oficina (
    id_oficina       INT NOT NULL,
    descripcion      VARCHAR(10) NOT NULL,
    ciudad           VARCHAR(30) NOT NULL,
    pais             VARCHAR(50) NOT NULL,
    region           VARCHAR(50) NULL,
    codigo_postal    VARCHAR(10) NOT NULL,
    telefono         VARCHAR(20) NOT NULL,
    linea_direccion1 VARCHAR(50) NOT NULL,
    linea_direccion2 VARCHAR(50) NULL,
    -- Auditoría
    fecha_carga      TIMESTAMP NOT NULL DEFAULT NOW(),
    usuario_carga    VARCHAR(100) NOT NULL DEFAULT CURRENT_USER,
    origen_datos     VARCHAR(50) NOT NULL DEFAULT 'OLTP_Jardineria'
);

CREATE INDEX ix_stg_oficina_id ON stg.stg_oficina(id_oficina);

-- ============================================================
-- 2) STG_Empleado
-- ============================================================

DROP TABLE IF EXISTS stg.stg_empleado;

CREATE TABLE stg.stg_empleado (
    id_empleado      INT NOT NULL,
    nombre           VARCHAR(50) NOT NULL,
    apellido1        VARCHAR(50) NOT NULL,
    apellido2        VARCHAR(50) NULL,
    extension        VARCHAR(10) NOT NULL,
    email            VARCHAR(100) NOT NULL,
    id_oficina       INT NOT NULL,
    id_jefe          INT NULL,
    puesto           VARCHAR(50) NULL,
    -- Auditoría
    fecha_carga      TIMESTAMP NOT NULL DEFAULT NOW(),
    usuario_carga    VARCHAR(100) NOT NULL DEFAULT CURRENT_USER,
    origen_datos     VARCHAR(50) NOT NULL DEFAULT 'OLTP_Jardineria'
);

CREATE INDEX ix_stg_empleado_id      ON stg.stg_empleado(id_empleado);
CREATE INDEX ix_stg_empleado_oficina ON stg.stg_empleado(id_oficina);

-- ============================================================
-- 3) STG_Categoria
-- ============================================================

DROP TABLE IF EXISTS stg.stg_categoria;

CREATE TABLE stg.stg_categoria (
    id_categoria       INT NOT NULL,
    desc_categoria     VARCHAR(50) NOT NULL,
    descripcion_texto  TEXT NULL,
    descripcion_html   TEXT NULL,
    imagen             VARCHAR(256) NULL,
    -- Auditoría
    fecha_carga        TIMESTAMP NOT NULL DEFAULT NOW(),
    usuario_carga      VARCHAR(100) NOT NULL DEFAULT CURRENT_USER,
    origen_datos       VARCHAR(50) NOT NULL DEFAULT 'OLTP_Jardineria'
);

CREATE INDEX ix_stg_categoria_id ON stg.stg_categoria(id_categoria);

-- ============================================================
-- 4) STG_Cliente
-- ============================================================

DROP TABLE IF EXISTS stg.stg_cliente;

CREATE TABLE stg.stg_cliente (
    id_cliente              INT NOT NULL,
    nombre_cliente          VARCHAR(50) NOT NULL,
    nombre_contacto         VARCHAR(30) NULL,
    apellido_contacto       VARCHAR(30) NULL,
    telefono                VARCHAR(15) NOT NULL,
    fax                     VARCHAR(15) NOT NULL,
    linea_direccion1        VARCHAR(50) NOT NULL,
    linea_direccion2        VARCHAR(50) NULL,
    ciudad                  VARCHAR(50) NOT NULL,
    region                  VARCHAR(50) NULL,
    pais                    VARCHAR(50) NULL,
    codigo_postal           VARCHAR(10) NULL,
    id_empleado_rep_ventas  INT NULL,
    limite_credito          NUMERIC(15,2) NULL,
    -- Auditoría
    fecha_carga             TIMESTAMP NOT NULL DEFAULT NOW(),
    usuario_carga           VARCHAR(100) NOT NULL DEFAULT CURRENT_USER,
    origen_datos            VARCHAR(50) NOT NULL DEFAULT 'OLTP_Jardineria'
);

CREATE INDEX ix_stg_cliente_id     ON stg.stg_cliente(id_cliente);
CREATE INDEX ix_stg_cliente_pais   ON stg.stg_cliente(pais);
CREATE INDEX ix_stg_cliente_ciudad ON stg.stg_cliente(ciudad);

-- ============================================================
-- 5) STG_Producto
-- ============================================================

DROP TABLE IF EXISTS stg.stg_producto;

CREATE TABLE stg.stg_producto (
    id_producto       VARCHAR(15) NOT NULL,
    nombre            VARCHAR(70) NOT NULL,
    categoria         INT NOT NULL,
    dimensiones       VARCHAR(25) NULL,
    proveedor         VARCHAR(50) NULL,
    descripcion       TEXT NULL,
    cantidad_en_stock SMALLINT NOT NULL,
    precio_venta      NUMERIC(15,2) NOT NULL,
    precio_proveedor  NUMERIC(15,2) NULL,
    -- Auditoría
    fecha_carga       TIMESTAMP NOT NULL DEFAULT NOW(),
    usuario_carga     VARCHAR(100) NOT NULL DEFAULT CURRENT_USER,
    origen_datos      VARCHAR(50) NOT NULL DEFAULT 'OLTP_Jardineria'
);

CREATE INDEX ix_stg_producto_id        ON stg.stg_producto(id_producto);
CREATE INDEX ix_stg_producto_categoria ON stg.stg_producto(categoria);

-- ============================================================
-- 6) STG_Pedido
-- ============================================================

DROP TABLE IF EXISTS stg.stg_pedido;

CREATE TABLE stg.stg_pedido (
    id_pedido       INT NOT NULL,
    fecha_pedido    DATE NOT NULL,
    fecha_esperada  DATE NOT NULL,
    fecha_entrega   DATE NULL,
    estado          VARCHAR(15) NOT NULL,
    comentarios     TEXT NULL,
    id_cliente      INT NOT NULL,
    -- Auditoría
    fecha_carga     TIMESTAMP NOT NULL DEFAULT NOW(),
    usuario_carga   VARCHAR(100) NOT NULL DEFAULT CURRENT_USER,
    origen_datos    VARCHAR(50) NOT NULL DEFAULT 'OLTP_Jardineria'
);

CREATE INDEX ix_stg_pedido_id      ON stg.stg_pedido(id_pedido);
CREATE INDEX ix_stg_pedido_cliente ON stg.stg_pedido(id_cliente);
CREATE INDEX ix_stg_pedido_fecha   ON stg.stg_pedido(fecha_pedido);

-- ============================================================
-- 7) STG_DetallePedido
-- Nota: PostgreSQL no soporta columnas calculadas persistidas igual que SQL Server.
--       Se usa una columna generada (GENERATED ALWAYS AS).
-- ============================================================

DROP TABLE IF EXISTS stg.stg_detalle_pedido;

CREATE TABLE stg.stg_detalle_pedido (
    id_pedido      INT NOT NULL,
    id_producto    VARCHAR(15) NOT NULL,
    cantidad       INT NOT NULL,
    precio_unidad  NUMERIC(15,2) NOT NULL,
    numero_linea   SMALLINT NOT NULL,
    -- Columna calculada equivalente
    importe        NUMERIC(15,2) GENERATED ALWAYS AS (cantidad * precio_unidad) STORED,
    -- Auditoría
    fecha_carga    TIMESTAMP NOT NULL DEFAULT NOW(),
    usuario_carga  VARCHAR(100) NOT NULL DEFAULT CURRENT_USER,
    origen_datos   VARCHAR(50) NOT NULL DEFAULT 'OLTP_Jardineria'
);

CREATE INDEX ix_stg_detalle_pedido_pedido   ON stg.stg_detalle_pedido(id_pedido);
CREATE INDEX ix_stg_detalle_pedido_producto ON stg.stg_detalle_pedido(id_producto);

-- ============================================================
-- 8) STG_Pago
-- ============================================================

DROP TABLE IF EXISTS stg.stg_pago;

CREATE TABLE stg.stg_pago (
    id_cliente      INT NOT NULL,
    forma_pago      VARCHAR(40) NOT NULL,
    id_transaccion  VARCHAR(50) NOT NULL,
    fecha_pago      DATE NOT NULL,
    total           NUMERIC(15,2) NOT NULL,
    -- Auditoría
    fecha_carga     TIMESTAMP NOT NULL DEFAULT NOW(),
    usuario_carga   VARCHAR(100) NOT NULL DEFAULT CURRENT_USER,
    origen_datos    VARCHAR(50) NOT NULL DEFAULT 'OLTP_Jardineria'
);

CREATE INDEX ix_stg_pago_cliente    ON stg.stg_pago(id_cliente);
CREATE INDEX ix_stg_pago_fecha      ON stg.stg_pago(fecha_pago);
CREATE INDEX ix_stg_pago_forma_pago ON stg.stg_pago(forma_pago);

-- ============================================================
-- 9) VISTA DE RESUMEN
-- ============================================================

CREATE OR REPLACE VIEW util.v_resumen_staging AS
SELECT 'stg_oficina'       AS tabla, COUNT(*) AS registros, MAX(fecha_carga) AS ultima_carga FROM stg.stg_oficina
UNION ALL
SELECT 'stg_empleado',       COUNT(*), MAX(fecha_carga) FROM stg.stg_empleado
UNION ALL
SELECT 'stg_categoria',      COUNT(*), MAX(fecha_carga) FROM stg.stg_categoria
UNION ALL
SELECT 'stg_cliente',        COUNT(*), MAX(fecha_carga) FROM stg.stg_cliente
UNION ALL
SELECT 'stg_producto',       COUNT(*), MAX(fecha_carga) FROM stg.stg_producto
UNION ALL
SELECT 'stg_pedido',         COUNT(*), MAX(fecha_carga) FROM stg.stg_pedido
UNION ALL
SELECT 'stg_detalle_pedido', COUNT(*), MAX(fecha_carga) FROM stg.stg_detalle_pedido
UNION ALL
SELECT 'stg_pago',           COUNT(*), MAX(fecha_carga) FROM stg.stg_pago;

-- ============================================================
-- 10) VERIFICACIÓN
-- ============================================================

SELECT table_schema AS esquema, table_name AS tabla
FROM information_schema.tables
WHERE table_schema = 'stg'
ORDER BY table_name;

-- Probar vista (debe mostrar 0 registros en todas las tablas)
SELECT * FROM util.v_resumen_staging ORDER BY tabla;
