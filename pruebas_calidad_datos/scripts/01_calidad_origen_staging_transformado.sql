-- =====================================================================
-- PRUEBAS DE CALIDAD DE DATOS - capas: origen, staging y transformado
-- Cada prueba cuenta los registros que incumplen una regla.
--   tipo ERROR: debe dar 0 (si no, estado FALLA)
--   tipo AVISO: situacion a revisar (estado AVISO si es mayor que 0)
-- Se espera: origen y staging con FALLAS (los errores originales) y la
-- capa transformada en OK (errores corregidos en la transformacion).
-- Requiere: jardineria, staging_jardineria (stg_ y trf_) ya cargadas.
-- =====================================================================
CREATE DATABASE IF NOT EXISTS jardineria_calidad;
USE jardineria_calidad;
DROP TABLE IF EXISTS resultado_pruebas;
CREATE TABLE resultado_pruebas (
  id INT AUTO_INCREMENT PRIMARY KEY,
  capa VARCHAR(15), dimension VARCHAR(20), prueba VARCHAR(90),
  tipo VARCHAR(6), encontrado BIGINT, estado VARCHAR(6),
  fecha DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- ---------- Capa: origen ----------
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Integridad', 'Pedidos con cliente inexistente', 'ERROR', COUNT(*) FROM jardineria.pedido p LEFT JOIN jardineria.cliente c ON c.ID_cliente=p.ID_cliente WHERE c.ID_cliente IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Integridad', 'Lineas de detalle con pedido inexistente', 'ERROR', COUNT(*) FROM jardineria.detalle_pedido d LEFT JOIN jardineria.pedido p ON p.ID_pedido=d.ID_pedido WHERE p.ID_pedido IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Integridad', 'Lineas de detalle con producto inexistente', 'ERROR', COUNT(*) FROM jardineria.detalle_pedido d LEFT JOIN jardineria.producto p ON p.ID_producto=d.ID_producto WHERE p.ID_producto IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Integridad', 'Productos con categoria inexistente', 'ERROR', COUNT(*) FROM jardineria.producto p LEFT JOIN jardineria.Categoria_producto c ON c.Id_Categoria=p.Categoria WHERE c.Id_Categoria IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Unicidad', 'Clientes repetidos (mismo nombre, ciudad y pais)', 'ERROR', COUNT(*) FROM (SELECT 1 FROM jardineria.cliente GROUP BY nombre_cliente, ciudad, pais HAVING COUNT(*)>1) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Unicidad', 'Lineas repetidas (mismo pedido y producto)', 'ERROR', COUNT(*) FROM (SELECT 1 FROM jardineria.detalle_pedido GROUP BY ID_pedido, ID_producto HAVING COUNT(*)>1) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Validez', 'Cantidad menor o igual a 0', 'ERROR', COUNT(*) FROM jardineria.detalle_pedido WHERE cantidad <= 0;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Validez', 'Precio por unidad negativo', 'ERROR', COUNT(*) FROM jardineria.detalle_pedido WHERE precio_unidad < 0;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Validez', 'Precio de venta negativo en productos', 'ERROR', COUNT(*) FROM jardineria.producto WHERE precio_venta < 0;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Validez', 'Estado de pedido fuera de la lista permitida', 'ERROR', COUNT(*) FROM jardineria.pedido WHERE estado NOT IN ('Entregado','Pendiente','Rechazado');
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Validez', 'Fecha de pedido fuera del rango 2000-2010', 'ERROR', COUNT(*) FROM jardineria.pedido WHERE fecha_pedido < '2000-01-01' OR fecha_pedido > '2010-12-31';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Completitud', 'Campos obligatorios nulos (pedido, detalle y cliente)', 'ERROR', COUNT(*) FROM (SELECT 1 FROM jardineria.pedido WHERE fecha_pedido IS NULL OR estado IS NULL OR ID_cliente IS NULL UNION ALL SELECT 1 FROM jardineria.detalle_pedido WHERE cantidad IS NULL OR precio_unidad IS NULL UNION ALL SELECT 1 FROM jardineria.cliente WHERE nombre_cliente IS NULL) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Formato', 'Textos con tildes danadas', 'ERROR', COUNT(*) FROM (SELECT nombre t FROM jardineria.producto UNION ALL SELECT Desc_Categoria FROM jardineria.Categoria_producto UNION ALL SELECT nombre_cliente FROM jardineria.cliente UNION ALL SELECT region FROM jardineria.cliente) z WHERE HEX(t) LIKE '%C383%' OR HEX(t) LIKE '%C382%';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Formato', 'Nombres con espacios sobrantes (producto y cliente)', 'ERROR', COUNT(*) FROM (SELECT nombre t FROM jardineria.producto UNION ALL SELECT nombre_cliente FROM jardineria.cliente) z WHERE t <> TRIM(t) OR t LIKE '%  %';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Consistencia', 'Pedidos sin lineas de detalle', 'AVISO', COUNT(*) FROM jardineria.pedido p LEFT JOIN (SELECT DISTINCT ID_pedido FROM jardineria.detalle_pedido) d ON d.ID_pedido=p.ID_pedido WHERE d.ID_pedido IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Consistencia', 'Productos con precio de venta menor al del proveedor', 'AVISO', COUNT(*) FROM jardineria.producto WHERE precio_proveedor IS NOT NULL AND precio_venta < precio_proveedor;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Completitud', 'Clientes sin region (nula o vacia)', 'AVISO', COUNT(*) FROM jardineria.cliente WHERE region IS NULL OR region = '';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Completitud', 'Productos sin dimensiones (nulas o vacias)', 'AVISO', COUNT(*) FROM jardineria.producto WHERE dimensiones IS NULL OR dimensiones = '';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Consistencia', 'Pedidos con fecha esperada anterior a la fecha del pedido', 'ERROR', COUNT(*) FROM jardineria.pedido WHERE fecha_esperada < fecha_pedido;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Consistencia', 'Pedidos Entregado sin fecha de entrega', 'ERROR', COUNT(*) FROM jardineria.pedido WHERE estado='Entregado' AND fecha_entrega IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'origen', 'Integridad', 'Pagos con cliente inexistente', 'ERROR', COUNT(*) FROM jardineria.pago g LEFT JOIN jardineria.cliente c ON c.ID_cliente=g.ID_cliente WHERE c.ID_cliente IS NULL;

-- ---------- Capa: staging ----------
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Integridad', 'Pedidos con cliente inexistente', 'ERROR', COUNT(*) FROM staging_jardineria.stg_pedido p LEFT JOIN staging_jardineria.stg_cliente c ON c.ID_cliente=p.ID_cliente WHERE c.ID_cliente IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Integridad', 'Lineas de detalle con pedido inexistente', 'ERROR', COUNT(*) FROM staging_jardineria.stg_detalle_pedido d LEFT JOIN staging_jardineria.stg_pedido p ON p.ID_pedido=d.ID_pedido WHERE p.ID_pedido IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Integridad', 'Lineas de detalle con producto inexistente', 'ERROR', COUNT(*) FROM staging_jardineria.stg_detalle_pedido d LEFT JOIN staging_jardineria.stg_producto p ON p.ID_producto=d.ID_producto WHERE p.ID_producto IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Integridad', 'Productos con categoria inexistente', 'ERROR', COUNT(*) FROM staging_jardineria.stg_producto p LEFT JOIN staging_jardineria.stg_categoria_producto c ON c.Id_Categoria=p.Categoria WHERE c.Id_Categoria IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Unicidad', 'Clientes repetidos (mismo nombre, ciudad y pais)', 'ERROR', COUNT(*) FROM (SELECT 1 FROM staging_jardineria.stg_cliente GROUP BY nombre_cliente, ciudad, pais HAVING COUNT(*)>1) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Unicidad', 'Lineas repetidas (mismo pedido y producto)', 'ERROR', COUNT(*) FROM (SELECT 1 FROM staging_jardineria.stg_detalle_pedido GROUP BY ID_pedido, ID_producto HAVING COUNT(*)>1) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Validez', 'Cantidad menor o igual a 0', 'ERROR', COUNT(*) FROM staging_jardineria.stg_detalle_pedido WHERE cantidad <= 0;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Validez', 'Precio por unidad negativo', 'ERROR', COUNT(*) FROM staging_jardineria.stg_detalle_pedido WHERE precio_unidad < 0;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Validez', 'Precio de venta negativo en productos', 'ERROR', COUNT(*) FROM staging_jardineria.stg_producto WHERE precio_venta < 0;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Validez', 'Estado de pedido fuera de la lista permitida', 'ERROR', COUNT(*) FROM staging_jardineria.stg_pedido WHERE estado NOT IN ('Entregado','Pendiente','Rechazado');
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Validez', 'Fecha de pedido fuera del rango 2000-2010', 'ERROR', COUNT(*) FROM staging_jardineria.stg_pedido WHERE fecha_pedido < '2000-01-01' OR fecha_pedido > '2010-12-31';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Completitud', 'Campos obligatorios nulos (pedido, detalle y cliente)', 'ERROR', COUNT(*) FROM (SELECT 1 FROM staging_jardineria.stg_pedido WHERE fecha_pedido IS NULL OR estado IS NULL OR ID_cliente IS NULL UNION ALL SELECT 1 FROM staging_jardineria.stg_detalle_pedido WHERE cantidad IS NULL OR precio_unidad IS NULL UNION ALL SELECT 1 FROM staging_jardineria.stg_cliente WHERE nombre_cliente IS NULL) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Formato', 'Textos con tildes danadas', 'ERROR', COUNT(*) FROM (SELECT nombre t FROM staging_jardineria.stg_producto UNION ALL SELECT Desc_Categoria FROM staging_jardineria.stg_categoria_producto UNION ALL SELECT nombre_cliente FROM staging_jardineria.stg_cliente UNION ALL SELECT region FROM staging_jardineria.stg_cliente) z WHERE HEX(t) LIKE '%C383%' OR HEX(t) LIKE '%C382%';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Formato', 'Nombres con espacios sobrantes (producto y cliente)', 'ERROR', COUNT(*) FROM (SELECT nombre t FROM staging_jardineria.stg_producto UNION ALL SELECT nombre_cliente FROM staging_jardineria.stg_cliente) z WHERE t <> TRIM(t) OR t LIKE '%  %';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Consistencia', 'Pedidos sin lineas de detalle', 'AVISO', COUNT(*) FROM staging_jardineria.stg_pedido p LEFT JOIN (SELECT DISTINCT ID_pedido FROM staging_jardineria.stg_detalle_pedido) d ON d.ID_pedido=p.ID_pedido WHERE d.ID_pedido IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Consistencia', 'Productos con precio de venta menor al del proveedor', 'AVISO', COUNT(*) FROM staging_jardineria.stg_producto WHERE precio_proveedor IS NOT NULL AND precio_venta < precio_proveedor;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Completitud', 'Clientes sin region (nula o vacia)', 'AVISO', COUNT(*) FROM staging_jardineria.stg_cliente WHERE region IS NULL OR region = '';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging', 'Completitud', 'Productos sin dimensiones (nulas o vacias)', 'AVISO', COUNT(*) FROM staging_jardineria.stg_producto WHERE dimensiones IS NULL OR dimensiones = '';

-- ---------- Capa: transformado ----------
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Integridad', 'Pedidos con cliente inexistente', 'ERROR', COUNT(*) FROM staging_jardineria.trf_pedido p LEFT JOIN staging_jardineria.trf_cliente c ON c.ID_cliente=p.ID_cliente WHERE c.ID_cliente IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Integridad', 'Lineas de detalle con pedido inexistente', 'ERROR', COUNT(*) FROM staging_jardineria.trf_detalle_pedido d LEFT JOIN staging_jardineria.trf_pedido p ON p.ID_pedido=d.ID_pedido WHERE p.ID_pedido IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Integridad', 'Lineas de detalle con producto inexistente', 'ERROR', COUNT(*) FROM staging_jardineria.trf_detalle_pedido d LEFT JOIN staging_jardineria.trf_producto p ON p.ID_producto=d.ID_producto WHERE p.ID_producto IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Integridad', 'Productos con categoria inexistente', 'ERROR', COUNT(*) FROM staging_jardineria.trf_producto p LEFT JOIN staging_jardineria.trf_categoria_producto c ON c.Id_Categoria=p.Categoria WHERE c.Id_Categoria IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Unicidad', 'Clientes repetidos (mismo nombre, ciudad y pais)', 'ERROR', COUNT(*) FROM (SELECT 1 FROM staging_jardineria.trf_cliente GROUP BY nombre_cliente, ciudad, pais HAVING COUNT(*)>1) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Unicidad', 'Lineas repetidas (mismo pedido y producto)', 'ERROR', COUNT(*) FROM (SELECT 1 FROM staging_jardineria.trf_detalle_pedido GROUP BY ID_pedido, ID_producto HAVING COUNT(*)>1) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Validez', 'Cantidad menor o igual a 0', 'ERROR', COUNT(*) FROM staging_jardineria.trf_detalle_pedido WHERE cantidad <= 0;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Validez', 'Precio por unidad negativo', 'ERROR', COUNT(*) FROM staging_jardineria.trf_detalle_pedido WHERE precio_unidad < 0;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Validez', 'Precio de venta negativo en productos', 'ERROR', COUNT(*) FROM staging_jardineria.trf_producto WHERE precio_venta < 0;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Validez', 'Estado de pedido fuera de la lista permitida', 'ERROR', COUNT(*) FROM staging_jardineria.trf_pedido WHERE estado NOT IN ('Entregado','Pendiente','Rechazado');
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Validez', 'Fecha de pedido fuera del rango 2000-2010', 'ERROR', COUNT(*) FROM staging_jardineria.trf_pedido WHERE fecha_pedido < '2000-01-01' OR fecha_pedido > '2010-12-31';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Completitud', 'Campos obligatorios nulos (pedido, detalle y cliente)', 'ERROR', COUNT(*) FROM (SELECT 1 FROM staging_jardineria.trf_pedido WHERE fecha_pedido IS NULL OR estado IS NULL OR ID_cliente IS NULL UNION ALL SELECT 1 FROM staging_jardineria.trf_detalle_pedido WHERE cantidad IS NULL OR precio_unidad IS NULL UNION ALL SELECT 1 FROM staging_jardineria.trf_cliente WHERE nombre_cliente IS NULL) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Formato', 'Textos con tildes danadas', 'ERROR', COUNT(*) FROM (SELECT nombre t FROM staging_jardineria.trf_producto UNION ALL SELECT Desc_Categoria FROM staging_jardineria.trf_categoria_producto UNION ALL SELECT nombre_cliente FROM staging_jardineria.trf_cliente UNION ALL SELECT region FROM staging_jardineria.trf_cliente) z WHERE HEX(t) LIKE '%C383%' OR HEX(t) LIKE '%C382%';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Formato', 'Nombres con espacios sobrantes (producto y cliente)', 'ERROR', COUNT(*) FROM (SELECT nombre t FROM staging_jardineria.trf_producto UNION ALL SELECT nombre_cliente FROM staging_jardineria.trf_cliente) z WHERE t <> TRIM(t) OR t LIKE '%  %';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Consistencia', 'Pedidos sin lineas de detalle', 'AVISO', COUNT(*) FROM staging_jardineria.trf_pedido p LEFT JOIN (SELECT DISTINCT ID_pedido FROM staging_jardineria.trf_detalle_pedido) d ON d.ID_pedido=p.ID_pedido WHERE d.ID_pedido IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Consistencia', 'Productos con precio de venta menor al del proveedor', 'AVISO', COUNT(*) FROM staging_jardineria.trf_producto WHERE precio_proveedor IS NOT NULL AND precio_venta < precio_proveedor;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Completitud', 'Clientes sin region (nula o vacia)', 'AVISO', COUNT(*) FROM staging_jardineria.trf_cliente WHERE region IS NULL OR region = '';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Completitud', 'Productos sin dimensiones (nulas o vacias)', 'AVISO', COUNT(*) FROM staging_jardineria.trf_producto WHERE dimensiones IS NULL OR dimensiones = '';
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Exactitud', 'total_linea distinto de cantidad por precio', 'ERROR', COUNT(*) FROM staging_jardineria.trf_detalle_pedido WHERE total_linea <> cantidad*precio_unidad;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'transformado', 'Exactitud', 'margen_unitario distinto de precio venta menos proveedor', 'ERROR', COUNT(*) FROM staging_jardineria.trf_producto WHERE margen_unitario <> precio_venta - IFNULL(precio_proveedor,0);

-- ---------- Conciliacion origen vs staging ----------
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging','Conciliacion','Diferencia de filas entre origen y staging (5 tablas)','ERROR', ABS((SELECT COUNT(*) FROM jardineria.Categoria_producto) - (SELECT COUNT(*) FROM staging_jardineria.stg_categoria_producto)) + ABS((SELECT COUNT(*) FROM jardineria.producto) - (SELECT COUNT(*) FROM staging_jardineria.stg_producto)) + ABS((SELECT COUNT(*) FROM jardineria.cliente) - (SELECT COUNT(*) FROM staging_jardineria.stg_cliente)) + ABS((SELECT COUNT(*) FROM jardineria.pedido) - (SELECT COUNT(*) FROM staging_jardineria.stg_pedido)) + ABS((SELECT COUNT(*) FROM jardineria.detalle_pedido) - (SELECT COUNT(*) FROM staging_jardineria.stg_detalle_pedido));
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging','Conciliacion','Diferencia de unidades vendidas entre origen y staging','ERROR', ABS((SELECT SUM(cantidad) FROM jardineria.detalle_pedido) - (SELECT SUM(cantidad) FROM staging_jardineria.stg_detalle_pedido));
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'staging','Conciliacion','Diferencia de valor de las lineas entre origen y staging','ERROR', ABS((SELECT SUM(cantidad*precio_unidad) FROM jardineria.detalle_pedido) - (SELECT SUM(cantidad*precio_unidad) FROM staging_jardineria.stg_detalle_pedido));

UPDATE resultado_pruebas SET estado = CASE WHEN encontrado = 0 THEN 'OK' WHEN tipo = 'AVISO' THEN 'AVISO' ELSE 'FALLA' END;
