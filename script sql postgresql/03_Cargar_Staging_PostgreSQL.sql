-- ============================================================
-- SCRIPT 03: CARGAR STAGING - POSTGRESQL
-- Base de Datos Destino: jardineria_staging
-- Base de Datos Origen:  jardineria
-- Nota: Ejecutar conectado a jardineria_staging.
--       Se usa el esquema público de jardineria mediante
--       dblink o, más simple, con el foreign schema.
--       En este script se asume que ambas BD están en el
--       mismo servidor y se usa la extensión dblink.
-- ============================================================

-- Habilitar dblink si no está instalado
CREATE EXTENSION IF NOT EXISTS dblink;

-- ============================================================
-- PASO 1: LIMPIAR TABLAS STAGING
-- ============================================================

TRUNCATE TABLE stg.stg_oficina;
TRUNCATE TABLE stg.stg_empleado;
TRUNCATE TABLE stg.stg_categoria;
TRUNCATE TABLE stg.stg_cliente;
TRUNCATE TABLE stg.stg_producto;
TRUNCATE TABLE stg.stg_pedido;
TRUNCATE TABLE stg.stg_detalle_pedido;
TRUNCATE TABLE stg.stg_pago;

-- ============================================================
-- PASO 2: CARGAR STG_Oficina
-- ============================================================

INSERT INTO stg.stg_oficina (
    id_oficina, descripcion, ciudad, pais, region,
    codigo_postal, telefono, linea_direccion1, linea_direccion2,
    fecha_carga, usuario_carga, origen_datos
)
SELECT
    id_oficina,
    descripcion,
    ciudad,
    pais,
    region,
    codigo_postal,
    telefono,
    linea_direccion1,
    linea_direccion2,
    NOW(),
    CURRENT_USER,
    'OLTP_Jardineria'
FROM dblink(
    'dbname=jardineria host=localhost port=5434 user=postgres password=123',
    'SELECT id_oficina, descripcion, ciudad, pais, region,
            codigo_postal, telefono, linea_direccion1, linea_direccion2
     FROM oficina'
) AS t(
    id_oficina INT, descripcion VARCHAR(10), ciudad VARCHAR(30),
    pais VARCHAR(50), region VARCHAR(50), codigo_postal VARCHAR(10),
    telefono VARCHAR(20), linea_direccion1 VARCHAR(50), linea_direccion2 VARCHAR(50)
);

-- ============================================================
-- PASO 3: CARGAR STG_Empleado
-- ============================================================

INSERT INTO stg.stg_empleado (
    id_empleado, nombre, apellido1, apellido2, extension,
    email, id_oficina, id_jefe, puesto,
    fecha_carga, usuario_carga, origen_datos
)
SELECT
    id_empleado,
    TRIM(nombre),
    TRIM(apellido1),
    TRIM(apellido2),
    extension,
    LOWER(TRIM(email)),
    id_oficina,
    id_jefe,
    puesto,
    NOW(),
    CURRENT_USER,
    'OLTP_Jardineria'
FROM dblink(
    'dbname=jardineria host=localhost port=5434 user=postgres password=123',
    'SELECT id_empleado, nombre, apellido1, apellido2, extension,
            email, id_oficina, id_jefe, puesto
     FROM empleado'
) AS t(
    id_empleado INT, nombre VARCHAR(50), apellido1 VARCHAR(50),
    apellido2 VARCHAR(50), extension VARCHAR(10), email VARCHAR(100),
    id_oficina INT, id_jefe INT, puesto VARCHAR(50)
);

-- ============================================================
-- PASO 4: CARGAR STG_Categoria
-- ============================================================

INSERT INTO stg.stg_categoria (
    id_categoria, desc_categoria, descripcion_texto,
    descripcion_html, imagen,
    fecha_carga, usuario_carga, origen_datos
)
SELECT
    id_categoria,
    desc_categoria,
    descripcion_texto,
    descripcion_html,
    imagen,
    NOW(),
    CURRENT_USER,
    'OLTP_Jardineria'
FROM dblink(
    'dbname=jardineria host=localhost port=5434 user=postgres password=123',
    'SELECT id_categoria, desc_categoria, descripcion_texto,
            descripcion_html, imagen
     FROM categoria_producto'
) AS t(
    id_categoria INT, desc_categoria VARCHAR(50),
    descripcion_texto TEXT, descripcion_html TEXT, imagen VARCHAR(256)
);

-- ============================================================
-- PASO 5: CARGAR STG_Cliente
-- ============================================================

INSERT INTO stg.stg_cliente (
    id_cliente, nombre_cliente, nombre_contacto, apellido_contacto,
    telefono, fax, linea_direccion1, linea_direccion2, ciudad, region,
    pais, codigo_postal, id_empleado_rep_ventas, limite_credito,
    fecha_carga, usuario_carga, origen_datos
)
SELECT
    id_cliente,
    TRIM(nombre_cliente),
    TRIM(nombre_contacto),
    TRIM(apellido_contacto),
    telefono,
    fax,
    linea_direccion1,
    linea_direccion2,
    TRIM(ciudad),
    region,
    pais,
    codigo_postal,
    id_empleado_rep_ventas,
    limite_credito,
    NOW(),
    CURRENT_USER,
    'OLTP_Jardineria'
FROM dblink(
    'dbname=jardineria host=localhost port=5434 user=postgres password=123',
    'SELECT id_cliente, nombre_cliente, nombre_contacto, apellido_contacto,
            telefono, fax, linea_direccion1, linea_direccion2, ciudad, region,
            pais, codigo_postal, id_empleado_rep_ventas, limite_credito
     FROM cliente'
) AS t(
    id_cliente INT, nombre_cliente VARCHAR(50), nombre_contacto VARCHAR(30),
    apellido_contacto VARCHAR(30), telefono VARCHAR(15), fax VARCHAR(15),
    linea_direccion1 VARCHAR(50), linea_direccion2 VARCHAR(50), ciudad VARCHAR(50),
    region VARCHAR(50), pais VARCHAR(50), codigo_postal VARCHAR(10),
    id_empleado_rep_ventas INT, limite_credito NUMERIC(15,2)
);

-- ============================================================
-- PASO 6: CARGAR STG_Producto
-- ============================================================

INSERT INTO stg.stg_producto (
    id_producto, nombre, categoria, dimensiones, proveedor,
    descripcion, cantidad_en_stock, precio_venta, precio_proveedor,
    fecha_carga, usuario_carga, origen_datos
)
SELECT
    id_producto,
    TRIM(nombre),
    categoria,
    dimensiones,
    proveedor,
    descripcion,
    cantidad_en_stock,
    precio_venta,
    precio_proveedor,
    NOW(),
    CURRENT_USER,
    'OLTP_Jardineria'
FROM dblink(
    'dbname=jardineria host=localhost port=5434 user=postgres password=123',
    'SELECT id_producto, nombre, categoria, dimensiones, proveedor,
            descripcion, cantidad_en_stock, precio_venta, precio_proveedor
     FROM producto'
) AS t(
    id_producto VARCHAR(15), nombre VARCHAR(70), categoria INT,
    dimensiones VARCHAR(25), proveedor VARCHAR(50), descripcion TEXT,
    cantidad_en_stock SMALLINT, precio_venta NUMERIC(15,2), precio_proveedor NUMERIC(15,2)
);

-- ============================================================
-- PASO 7: CARGAR STG_Pedido
-- ============================================================

INSERT INTO stg.stg_pedido (
    id_pedido, fecha_pedido, fecha_esperada, fecha_entrega,
    estado, comentarios, id_cliente,
    fecha_carga, usuario_carga, origen_datos
)
SELECT
    id_pedido,
    fecha_pedido,
    fecha_esperada,
    fecha_entrega,
    estado,
    comentarios,
    id_cliente,
    NOW(),
    CURRENT_USER,
    'OLTP_Jardineria'
FROM dblink(
    'dbname=jardineria host=localhost port=5434 user=postgres password=123',
    'SELECT id_pedido, fecha_pedido, fecha_esperada, fecha_entrega,
            estado, comentarios, id_cliente
     FROM pedido'
) AS t(
    id_pedido INT, fecha_pedido DATE, fecha_esperada DATE,
    fecha_entrega DATE, estado VARCHAR(15), comentarios TEXT, id_cliente INT
);

-- ============================================================
-- PASO 8: CARGAR STG_DetallePedido
-- ============================================================

INSERT INTO stg.stg_detalle_pedido (
    id_pedido, id_producto, cantidad, precio_unidad, numero_linea,
    fecha_carga, usuario_carga, origen_datos
)
SELECT
    id_pedido,
    id_producto,
    cantidad,
    precio_unidad,
    numero_linea,
    NOW(),
    CURRENT_USER,
    'OLTP_Jardineria'
FROM dblink(
    'dbname=jardineria host=localhost port=5434 user=postgres password=123',
    'SELECT id_pedido, id_producto, cantidad, precio_unidad, numero_linea
     FROM detalle_pedido'
) AS t(
    id_pedido INT, id_producto VARCHAR(15), cantidad INT,
    precio_unidad NUMERIC(15,2), numero_linea SMALLINT
);

-- ============================================================
-- PASO 9: CARGAR STG_Pago
-- ============================================================

INSERT INTO stg.stg_pago (
    id_cliente, forma_pago, id_transaccion, fecha_pago, total,
    fecha_carga, usuario_carga, origen_datos
)
SELECT
    id_cliente,
    forma_pago,
    id_transaccion,
    fecha_pago,
    total,
    NOW(),
    CURRENT_USER,
    'OLTP_Jardineria'
FROM dblink(
    'dbname=jardineria host=localhost port=5434 user=postgres password=123',
    'SELECT id_cliente, forma_pago, id_transaccion, fecha_pago, total
     FROM pago'
) AS t(
    id_cliente INT, forma_pago VARCHAR(40), id_transaccion VARCHAR(50),
    fecha_pago DATE, total NUMERIC(15,2)
);

-- ============================================================
-- PASO 10: ACTUALIZAR CONFIGURACIÓN
-- ============================================================

UPDATE util.configuracion
SET valor = TO_CHAR(NOW(), 'YYYY-MM-DD HH24:MI:SS'),
    fecha_actualizacion = NOW()
WHERE parametro = 'UltimaCargaCompleta';

-- ============================================================
-- PASO 11: RESUMEN DE CARGA
-- ============================================================

SELECT * FROM util.v_resumen_staging ORDER BY tabla;
