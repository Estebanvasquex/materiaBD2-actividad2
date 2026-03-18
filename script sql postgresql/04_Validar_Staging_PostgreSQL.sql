-- ============================================================
-- SCRIPT 04: VALIDAR DATOS EN STAGING - POSTGRESQL
-- Base de Datos: jardineria_staging
-- Propósito: Verificar calidad e integridad de datos cargados
-- ============================================================

-- ============================================================
-- 1) VALIDACIÓN DE COMPLETITUD (conteo OLTP vs Staging)
-- Nota: usa dblink para consultar jardineria desde staging
-- ============================================================

CREATE EXTENSION IF NOT EXISTS dblink;

SELECT
    src.tabla,
    src.oltp,
    stg_cnt.staging,
    CASE WHEN src.oltp = stg_cnt.staging THEN 'OK' ELSE 'DIFERENCIA' END AS estado
FROM (
    SELECT 'oficina'        AS tabla, cnt AS oltp FROM dblink('dbname=jardineria host=localhost port=5434 user=postgres password=123','SELECT COUNT(*) FROM oficina')        AS t(cnt BIGINT)
    UNION ALL
    SELECT 'empleado',       cnt FROM dblink('dbname=jardineria host=localhost port=5434 user=postgres password=123','SELECT COUNT(*) FROM empleado')       AS t(cnt BIGINT)
    UNION ALL
    SELECT 'categoria_producto', cnt FROM dblink('dbname=jardineria host=localhost port=5434 user=postgres password=123','SELECT COUNT(*) FROM categoria_producto') AS t(cnt BIGINT)
    UNION ALL
    SELECT 'cliente',        cnt FROM dblink('dbname=jardineria host=localhost port=5434 user=postgres password=123','SELECT COUNT(*) FROM cliente')        AS t(cnt BIGINT)
    UNION ALL
    SELECT 'producto',       cnt FROM dblink('dbname=jardineria host=localhost port=5434 user=postgres password=123','SELECT COUNT(*) FROM producto')       AS t(cnt BIGINT)
    UNION ALL
    SELECT 'pedido',         cnt FROM dblink('dbname=jardineria host=localhost port=5434 user=postgres password=123','SELECT COUNT(*) FROM pedido')         AS t(cnt BIGINT)
    UNION ALL
    SELECT 'detalle_pedido', cnt FROM dblink('dbname=jardineria host=localhost port=5434 user=postgres password=123','SELECT COUNT(*) FROM detalle_pedido') AS t(cnt BIGINT)
    UNION ALL
    SELECT 'pago',           cnt FROM dblink('dbname=jardineria host=localhost port=5434 user=postgres password=123','SELECT COUNT(*) FROM pago')           AS t(cnt BIGINT)
) AS src
JOIN (
    SELECT 'oficina'         AS tabla, COUNT(*) AS staging FROM stg.stg_oficina
    UNION ALL SELECT 'empleado',           COUNT(*) FROM stg.stg_empleado
    UNION ALL SELECT 'categoria_producto', COUNT(*) FROM stg.stg_categoria
    UNION ALL SELECT 'cliente',            COUNT(*) FROM stg.stg_cliente
    UNION ALL SELECT 'producto',           COUNT(*) FROM stg.stg_producto
    UNION ALL SELECT 'pedido',             COUNT(*) FROM stg.stg_pedido
    UNION ALL SELECT 'detalle_pedido',     COUNT(*) FROM stg.stg_detalle_pedido
    UNION ALL SELECT 'pago',               COUNT(*) FROM stg.stg_pago
) AS stg_cnt ON src.tabla = stg_cnt.tabla
ORDER BY src.tabla;

-- ============================================================
-- 2) VALIDACIÓN DE INTEGRIDAD (campos NULL en campos críticos)
-- ============================================================

SELECT 'Clientes sin nombre'          AS validacion, COUNT(*) AS registros FROM stg.stg_cliente      WHERE nombre_cliente IS NULL OR TRIM(nombre_cliente) = ''
UNION ALL
SELECT 'Productos sin precio',         COUNT(*) FROM stg.stg_producto     WHERE precio_venta IS NULL OR precio_venta <= 0
UNION ALL
SELECT 'Pedidos sin cliente',          COUNT(*) FROM stg.stg_pedido       WHERE id_cliente IS NULL
UNION ALL
SELECT 'Detalle con cantidad inválida',COUNT(*) FROM stg.stg_detalle_pedido WHERE cantidad IS NULL OR cantidad <= 0
UNION ALL
SELECT 'Pagos con monto inválido',     COUNT(*) FROM stg.stg_pago         WHERE total IS NULL OR total <= 0;

-- ============================================================
-- 3) VALIDACIÓN DE INTEGRIDAD REFERENCIAL
-- ============================================================

SELECT 'Empleados con oficina inexistente' AS validacion, COUNT(*) AS registros
FROM stg.stg_empleado e
WHERE NOT EXISTS (SELECT 1 FROM stg.stg_oficina o WHERE o.id_oficina = e.id_oficina)
UNION ALL
SELECT 'Clientes con empleado inexistente', COUNT(*)
FROM stg.stg_cliente c
WHERE id_empleado_rep_ventas IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM stg.stg_empleado e WHERE e.id_empleado = c.id_empleado_rep_ventas)
UNION ALL
SELECT 'Productos con categoría inexistente', COUNT(*)
FROM stg.stg_producto p
WHERE NOT EXISTS (SELECT 1 FROM stg.stg_categoria c WHERE c.id_categoria = p.categoria)
UNION ALL
SELECT 'Pedidos con cliente inexistente', COUNT(*)
FROM stg.stg_pedido p
WHERE NOT EXISTS (SELECT 1 FROM stg.stg_cliente c WHERE c.id_cliente = p.id_cliente)
UNION ALL
SELECT 'Detalle con pedido inexistente', COUNT(*)
FROM stg.stg_detalle_pedido dp
WHERE NOT EXISTS (SELECT 1 FROM stg.stg_pedido p WHERE p.id_pedido = dp.id_pedido)
UNION ALL
SELECT 'Detalle con producto inexistente', COUNT(*)
FROM stg.stg_detalle_pedido dp
WHERE NOT EXISTS (SELECT 1 FROM stg.stg_producto p WHERE p.id_producto = dp.id_producto)
UNION ALL
SELECT 'Pagos con cliente inexistente', COUNT(*)
FROM stg.stg_pago pg
WHERE NOT EXISTS (SELECT 1 FROM stg.stg_cliente c WHERE c.id_cliente = pg.id_cliente);

-- ============================================================
-- 4) VALIDACIÓN DE DUPLICADOS
-- ============================================================

SELECT 'Oficinas duplicadas'  AS validacion, COUNT(*) AS registros FROM (SELECT id_oficina  FROM stg.stg_oficina  GROUP BY id_oficina  HAVING COUNT(*) > 1) t
UNION ALL
SELECT 'Empleados duplicados', COUNT(*) FROM (SELECT id_empleado FROM stg.stg_empleado GROUP BY id_empleado HAVING COUNT(*) > 1) t
UNION ALL
SELECT 'Clientes duplicados',  COUNT(*) FROM (SELECT id_cliente  FROM stg.stg_cliente  GROUP BY id_cliente  HAVING COUNT(*) > 1) t
UNION ALL
SELECT 'Productos duplicados', COUNT(*) FROM (SELECT id_producto FROM stg.stg_producto GROUP BY id_producto HAVING COUNT(*) > 1) t;

-- ============================================================
-- 5) VALIDACIÓN DE RANGOS DE FECHAS
-- ============================================================

SELECT
    MIN(fecha_pedido)  AS fecha_minima,
    MAX(fecha_pedido)  AS fecha_maxima,
    COUNT(*)           AS total_pedidos
FROM stg.stg_pedido;

SELECT 'Pedidos con fecha entrega antes de pedido' AS validacion, COUNT(*) AS registros
FROM stg.stg_pedido
WHERE fecha_entrega IS NOT NULL AND fecha_entrega < fecha_pedido
UNION ALL
SELECT 'Pedidos con fecha esperada antes de pedido', COUNT(*)
FROM stg.stg_pedido
WHERE fecha_esperada < fecha_pedido;

SELECT
    MIN(fecha_pago) AS fecha_minima,
    MAX(fecha_pago) AS fecha_maxima,
    COUNT(*)        AS total_pagos
FROM stg.stg_pago;

-- ============================================================
-- 6) ESTADÍSTICAS DE CALIDAD
-- ============================================================

-- Distribución por estado de pedido
SELECT
    estado,
    COUNT(*) AS total,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM stg.stg_pedido), 2) AS porcentaje
FROM stg.stg_pedido
GROUP BY estado
ORDER BY total DESC;

-- Distribución por forma de pago
SELECT
    forma_pago,
    COUNT(*)   AS total,
    SUM(total) AS monto_total,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM stg.stg_pago), 2) AS porcentaje
FROM stg.stg_pago
GROUP BY forma_pago
ORDER BY total DESC;

-- Productos por categoría
SELECT
    c.desc_categoria,
    COUNT(p.id_producto) AS total_productos
FROM stg.stg_categoria c
LEFT JOIN stg.stg_producto p ON c.id_categoria = p.categoria
GROUP BY c.desc_categoria
ORDER BY total_productos DESC;

-- ============================================================
-- 7) TABLA DE RESUMEN DE VALIDACIONES
-- ============================================================

DROP TABLE IF EXISTS util.validaciones_staging;

CREATE TABLE util.validaciones_staging (
    validacion_id    SERIAL PRIMARY KEY,
    fecha_validacion TIMESTAMP NOT NULL DEFAULT NOW(),
    tipo_validacion  VARCHAR(50) NOT NULL,
    tabla            VARCHAR(50) NULL,
    cantidad_errores INT NOT NULL,
    descripcion      VARCHAR(500) NULL,
    estado           VARCHAR(20) NOT NULL  -- 'OK', 'Warning', 'Error'
);
