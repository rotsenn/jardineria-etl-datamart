-- EA3 Proceso ETL | Néstor | Bases de Datos II

-- ===== PASO 1 y 2: STAGING Y EXTRACCION =====
-- Verificar Staging
USE staging_jardineria;

SELECT 'stg_categoria_producto' AS tabla, COUNT(*) AS filas FROM stg_categoria_producto
UNION ALL SELECT 'stg_producto', COUNT(*) FROM stg_producto
UNION ALL SELECT 'stg_cliente', COUNT(*) FROM stg_cliente
UNION ALL SELECT 'stg_pedido', COUNT(*) FROM stg_pedido
UNION ALL SELECT 'stg_detalle_pedido', COUNT(*) FROM stg_detalle_pedido;

SELECT 'Pedidos con cliente inexistente' AS problema, COUNT(*) AS cantidad
FROM stg_pedido p LEFT JOIN stg_cliente c ON c.ID_cliente = p.ID_cliente
WHERE c.ID_cliente IS NULL
UNION ALL
SELECT 'Lineas con pedido inexistente', COUNT(*)
FROM stg_detalle_pedido d LEFT JOIN stg_pedido p ON p.ID_pedido = d.ID_pedido
WHERE p.ID_pedido IS NULL
UNION ALL
SELECT 'Lineas con producto inexistente', COUNT(*)
FROM stg_detalle_pedido d LEFT JOIN stg_producto p ON p.ID_producto = d.ID_producto
WHERE p.ID_producto IS NULL
UNION ALL
SELECT 'Productos con categoria inexistente', COUNT(*)
FROM stg_producto p LEFT JOIN stg_categoria_producto c ON c.Id_Categoria = p.Categoria
WHERE c.Id_Categoria IS NULL
UNION ALL
SELECT 'Clientes con nombre repetido', COUNT(*)
FROM (SELECT nombre_cliente FROM stg_cliente GROUP BY nombre_cliente HAVING COUNT(*) > 1) x
UNION ALL
SELECT 'Grupos de posibles pedidos repetidos', COUNT(*)
FROM (SELECT fecha_pedido, estado, ID_cliente FROM stg_pedido
      GROUP BY fecha_pedido, estado, ID_cliente HAVING COUNT(*) > 1) x;

-- EA3_02_extraccion.sql

USE staging_jardineria;

-- Tabla de control: guarda el resultado de cada extraccion
CREATE TABLE IF NOT EXISTS log_extraccion (
  id INT AUTO_INCREMENT PRIMARY KEY,
  tabla VARCHAR(30),
  filas_origen INT,
  filas_staging INT,
  resultado VARCHAR(10),
  fecha DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Se vacia Staging para poder repetir la extraccion sin duplicar datos
TRUNCATE TABLE stg_detalle_pedido;
TRUNCATE TABLE stg_pedido;
TRUNCATE TABLE stg_cliente;
TRUNCATE TABLE stg_producto;
TRUNCATE TABLE stg_categoria_producto;

-- Extraccion: origen (jardineria) -> staging
INSERT INTO stg_categoria_producto (Id_Categoria, Desc_Categoria)
SELECT Id_Categoria, Desc_Categoria FROM jardineria.Categoria_producto;

INSERT INTO stg_producto
 (ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor)
SELECT ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor
FROM jardineria.producto;

INSERT INTO stg_cliente (ID_cliente, nombre_cliente, ciudad, region, pais, limite_credito)
SELECT ID_cliente, nombre_cliente, ciudad, region, pais, limite_credito
FROM jardineria.cliente;

INSERT INTO stg_pedido (ID_pedido, fecha_pedido, estado, ID_cliente)
SELECT ID_pedido, fecha_pedido, estado, ID_cliente FROM jardineria.pedido;

INSERT INTO stg_detalle_pedido (ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea)
SELECT ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea
FROM jardineria.detalle_pedido;

-- Registro de control de esta extraccion
INSERT INTO log_extraccion (tabla, filas_origen, filas_staging, resultado)
SELECT 'categoria_producto', o.n, s.n, IF(o.n = s.n, 'OK', 'ERROR')
FROM (SELECT COUNT(*) n FROM jardineria.Categoria_producto) o,
     (SELECT COUNT(*) n FROM stg_categoria_producto) s;
INSERT INTO log_extraccion (tabla, filas_origen, filas_staging, resultado)
SELECT 'producto', o.n, s.n, IF(o.n = s.n, 'OK', 'ERROR')
FROM (SELECT COUNT(*) n FROM jardineria.producto) o,
     (SELECT COUNT(*) n FROM stg_producto) s;
INSERT INTO log_extraccion (tabla, filas_origen, filas_staging, resultado)
SELECT 'cliente', o.n, s.n, IF(o.n = s.n, 'OK', 'ERROR')
FROM (SELECT COUNT(*) n FROM jardineria.cliente) o,
     (SELECT COUNT(*) n FROM stg_cliente) s;
INSERT INTO log_extraccion (tabla, filas_origen, filas_staging, resultado)
SELECT 'pedido', o.n, s.n, IF(o.n = s.n, 'OK', 'ERROR')
FROM (SELECT COUNT(*) n FROM jardineria.pedido) o,
     (SELECT COUNT(*) n FROM stg_pedido) s;
INSERT INTO log_extraccion (tabla, filas_origen, filas_staging, resultado)
SELECT 'detalle_pedido', o.n, s.n, IF(o.n = s.n, 'OK', 'ERROR')
FROM (SELECT COUNT(*) n FROM jardineria.detalle_pedido) o,
     (SELECT COUNT(*) n FROM stg_detalle_pedido) s;

-- ===== PASO 3: TRANSFORMACION =====

-- EA3_03_transformacion.sql

USE staging_jardineria;

DROP TABLE IF EXISTS trf_detalle_pedido, trf_pedido, trf_cliente, trf_producto,
                     trf_categoria_producto, map_cliente, rechazo_registros;

CREATE TABLE rechazo_registros (
  id INT AUTO_INCREMENT PRIMARY KEY,
  tabla_origen VARCHAR(30),
  clave VARCHAR(60),
  motivo VARCHAR(80),
  fecha DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- 1. Copias de trabajo (solo estas se modifican; stg_ queda intacta)
CREATE TABLE trf_categoria_producto AS
  SELECT Id_Categoria, Desc_Categoria FROM stg_categoria_producto;
CREATE TABLE trf_producto AS
  SELECT ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor
  FROM stg_producto;
CREATE TABLE trf_cliente AS
  SELECT ID_cliente, nombre_cliente, ciudad, region, pais, limite_credito FROM stg_cliente;
CREATE TABLE trf_pedido AS
  SELECT ID_pedido, fecha_pedido, estado, ID_cliente FROM stg_pedido;
CREATE TABLE trf_detalle_pedido AS
  SELECT ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea FROM stg_detalle_pedido;

-- 2. LIMPIEZA: tildes mal codificadas. Solo se tocan los textos que tienen el dano.
UPDATE trf_producto SET nombre = CONVERT(CAST(CONVERT(nombre USING latin1) AS BINARY) USING utf8mb4)
 WHERE HEX(nombre) LIKE '%C383%' OR HEX(nombre) LIKE '%C382%';
-- Dos productos quedan con un dano doble que se corrige reemplazando el texto exacto
UPDATE trf_producto SET nombre = REPLACE(nombre, CONVERT(0xC382C2AA USING utf8mb4), CONVERT(0xC2AA USING utf8mb4));  -- Aª -> ª
UPDATE trf_producto SET nombre = REPLACE(nombre, CONVERT(0xC383E2809C USING utf8mb4), CONVERT(0xC393 USING utf8mb4)); -- A" -> O con tilde

UPDATE trf_categoria_producto SET Desc_Categoria = CONVERT(CAST(CONVERT(Desc_Categoria USING latin1) AS BINARY) USING utf8mb4)
 WHERE HEX(Desc_Categoria) LIKE '%C383%' OR HEX(Desc_Categoria) LIKE '%C382%';

UPDATE trf_cliente SET nombre_cliente = CONVERT(CAST(CONVERT(nombre_cliente USING latin1) AS BINARY) USING utf8mb4)
 WHERE HEX(nombre_cliente) LIKE '%C383%' OR HEX(nombre_cliente) LIKE '%C382%';
UPDATE trf_cliente SET region = CONVERT(CAST(CONVERT(region USING latin1) AS BINARY) USING utf8mb4)
 WHERE HEX(region) LIKE '%C383%' OR HEX(region) LIKE '%C382%';

-- 3. LIMPIEZA: espacios sobrantes al inicio, al final y dobles
UPDATE trf_producto SET nombre = TRIM(REGEXP_REPLACE(nombre, ' +', ' '));
UPDATE trf_cliente  SET nombre_cliente = TRIM(REGEXP_REPLACE(nombre_cliente, ' +', ' ')),
                        ciudad = TRIM(ciudad);

-- 4. NORMALIZACION: paises en español, vacios con un valor claro
UPDATE trf_cliente SET pais = CASE pais
    WHEN 'Spain'          THEN CONVERT(0x45737061C3B161 USING utf8mb4)   -- Espana con ene
    WHEN 'USA'            THEN 'Estados Unidos'
    WHEN 'France'         THEN 'Francia'
    WHEN 'United Kingdom' THEN 'Reino Unido'
    ELSE pais END;
UPDATE trf_cliente SET region = CONVERT(0x53696E2072656769C3B36E USING utf8mb4)  -- Sin region con tilde
 WHERE region IS NULL OR region = '';
UPDATE trf_producto SET dimensiones = 'Sin especificar'
 WHERE dimensiones IS NULL OR dimensiones = '';

-- 5. DUPLICADOS: clientes iguales en nombre, ciudad, pais y limite de credito
CREATE TABLE map_cliente AS
  SELECT c.ID_cliente AS ID_original, k.ID_final
  FROM trf_cliente c
  JOIN (SELECT nombre_cliente, ciudad, pais, limite_credito, MIN(ID_cliente) AS ID_final
        FROM trf_cliente GROUP BY nombre_cliente, ciudad, pais, limite_credito
        HAVING COUNT(*) > 1) k
    ON k.nombre_cliente = c.nombre_cliente AND k.ciudad = c.ciudad
   AND k.pais = c.pais AND k.limite_credito <=> c.limite_credito
  WHERE c.ID_cliente <> k.ID_final;

INSERT INTO rechazo_registros (tabla_origen, clave, motivo)
SELECT 'cliente', ID_original, CONCAT('Cliente duplicado del ', ID_final) FROM map_cliente;

UPDATE trf_pedido p JOIN map_cliente m ON m.ID_original = p.ID_cliente
   SET p.ID_cliente = m.ID_final;
DELETE c FROM trf_cliente c JOIN map_cliente m ON m.ID_original = c.ID_cliente;

-- 6. INTEGRIDAD: se apartan los registros que apuntan a datos inexistentes
INSERT INTO rechazo_registros (tabla_origen, clave, motivo)
SELECT 'detalle_pedido', CONCAT(d.ID_pedido, '/', d.ID_producto), 'Pedido inexistente'
FROM trf_detalle_pedido d LEFT JOIN trf_pedido p ON p.ID_pedido = d.ID_pedido
WHERE p.ID_pedido IS NULL;

INSERT INTO rechazo_registros (tabla_origen, clave, motivo)
SELECT 'detalle_pedido', CONCAT(d.ID_pedido, '/', d.ID_producto), 'Pedido sin cliente valido'
FROM trf_detalle_pedido d JOIN trf_pedido p ON p.ID_pedido = d.ID_pedido
LEFT JOIN trf_cliente c ON c.ID_cliente = p.ID_cliente
WHERE c.ID_cliente IS NULL;

INSERT INTO rechazo_registros (tabla_origen, clave, motivo)
SELECT 'detalle_pedido', CONCAT(d.ID_pedido, '/', d.ID_producto), 'Producto inexistente'
FROM trf_detalle_pedido d LEFT JOIN trf_producto p ON p.ID_producto = d.ID_producto
WHERE p.ID_producto IS NULL;

INSERT INTO rechazo_registros (tabla_origen, clave, motivo)
SELECT 'pedido', p.ID_pedido, 'Cliente inexistente'
FROM trf_pedido p LEFT JOIN trf_cliente c ON c.ID_cliente = p.ID_cliente
WHERE c.ID_cliente IS NULL;

DELETE d FROM trf_detalle_pedido d
LEFT JOIN trf_pedido p ON p.ID_pedido = d.ID_pedido
LEFT JOIN trf_cliente c ON c.ID_cliente = p.ID_cliente
LEFT JOIN trf_producto pr ON pr.ID_producto = d.ID_producto
WHERE p.ID_pedido IS NULL OR c.ID_cliente IS NULL OR pr.ID_producto IS NULL;

DELETE p FROM trf_pedido p LEFT JOIN trf_cliente c ON c.ID_cliente = p.ID_cliente
WHERE c.ID_cliente IS NULL;

-- 7. ENRIQUECIMIENTO: campos calculados que usara el data mart
ALTER TABLE trf_detalle_pedido ADD COLUMN total_linea DECIMAL(15,2);
UPDATE trf_detalle_pedido SET total_linea = cantidad * precio_unidad;

ALTER TABLE trf_producto ADD COLUMN margen_unitario DECIMAL(15,2),
                         ADD COLUMN Desc_Categoria VARCHAR(50);
UPDATE trf_producto SET margen_unitario = precio_venta - IFNULL(precio_proveedor, 0);
UPDATE trf_producto p JOIN trf_categoria_producto c ON c.Id_Categoria = p.Categoria
   SET p.Desc_Categoria = c.Desc_Categoria;

-- ===== PASO 4: CARGA =====

-- EA3_04_carga.sql

-- EA3_04_carga.sql : creación y carga del data mart final
DROP DATABASE IF EXISTS jardineria_dm_final;
CREATE DATABASE jardineria_dm_final CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
USE jardineria_dm_final;

SET lc_time_names = 'es_ES';

-- 1) Estructura del modelo estrella
CREATE TABLE Dim_Tiempo (
  ID_Fecha    INT PRIMARY KEY,
  Fecha       DATE NOT NULL,
  Anio        SMALLINT NOT NULL,
  Semestre    TINYINT NOT NULL,
  Trimestre   TINYINT NOT NULL,
  Mes         TINYINT NOT NULL,
  Nombre_Mes  VARCHAR(15) NOT NULL,
  Dia         TINYINT NOT NULL,
  Dia_Semana  VARCHAR(15) NOT NULL
) ENGINE=InnoDB;

CREATE TABLE Dim_Producto (
  ID_Producto      VARCHAR(15) PRIMARY KEY,
  Nombre           VARCHAR(70),
  Dimensiones      VARCHAR(25),
  Proveedor        VARCHAR(50),
  Precio_Venta     DECIMAL(15,2),
  Precio_Proveedor DECIMAL(15,2),
  Margen_Unitario  DECIMAL(15,2),
  Id_Categoria     INT,
  Desc_Categoria   VARCHAR(50)
) ENGINE=InnoDB;

CREATE TABLE Dim_Cliente (
  ID_Cliente     INT PRIMARY KEY,
  Nombre_Cliente VARCHAR(50),
  Ciudad         VARCHAR(50),
  Region         VARCHAR(50),
  Pais           VARCHAR(50),
  Limite_Credito DECIMAL(15,2)
) ENGINE=InnoDB;

CREATE TABLE Fact_Ventas (
  ID_Venta      INT AUTO_INCREMENT PRIMARY KEY,
  ID_Fecha      INT NOT NULL,
  ID_Producto   VARCHAR(15) NOT NULL,
  ID_Cliente    INT NOT NULL,
  ID_Pedido     INT NOT NULL,
  Numero_Linea  SMALLINT,
  Estado_Pedido VARCHAR(15),
  Cantidad      INT,
  Precio_Unidad DECIMAL(15,2),
  Total_Linea   DECIMAL(15,2),
  CONSTRAINT fk_fv_tiempo   FOREIGN KEY (ID_Fecha)    REFERENCES Dim_Tiempo(ID_Fecha),
  CONSTRAINT fk_fv_producto FOREIGN KEY (ID_Producto) REFERENCES Dim_Producto(ID_Producto),
  CONSTRAINT fk_fv_cliente  FOREIGN KEY (ID_Cliente)  REFERENCES Dim_Cliente(ID_Cliente)
) ENGINE=InnoDB;

-- 2) Carga de dimensiones
INSERT INTO Dim_Tiempo
SELECT DISTINCT
  CAST(DATE_FORMAT(fecha_pedido,'%Y%m%d') AS UNSIGNED),
  fecha_pedido,
  YEAR(fecha_pedido),
  IF(MONTH(fecha_pedido) <= 6, 1, 2),
  QUARTER(fecha_pedido),
  MONTH(fecha_pedido),
  CONCAT(UPPER(LEFT(MONTHNAME(fecha_pedido),1)), SUBSTRING(MONTHNAME(fecha_pedido),2)),
  DAY(fecha_pedido),
  CONCAT(UPPER(LEFT(DAYNAME(fecha_pedido),1)), SUBSTRING(DAYNAME(fecha_pedido),2))
FROM staging_jardineria.trf_pedido
WHERE fecha_pedido IS NOT NULL;

INSERT INTO Dim_Producto
SELECT ID_producto, nombre, dimensiones, proveedor, precio_venta,
       precio_proveedor, margen_unitario, Categoria, Desc_Categoria
FROM staging_jardineria.trf_producto;

INSERT INTO Dim_Cliente
SELECT ID_cliente, nombre_cliente, ciudad, region, pais, limite_credito
FROM staging_jardineria.trf_cliente;

-- 3) Carga de hechos (una fila por línea de detalle)
INSERT INTO Fact_Ventas
  (ID_Fecha, ID_Producto, ID_Cliente, ID_Pedido, Numero_Linea, Estado_Pedido,
   Cantidad, Precio_Unidad, Total_Linea)
SELECT
  CAST(DATE_FORMAT(p.fecha_pedido,'%Y%m%d') AS UNSIGNED),
  d.ID_producto, p.ID_cliente, d.ID_pedido, d.numero_linea, p.estado,
  d.cantidad, d.precio_unidad, d.total_linea
FROM staging_jardineria.trf_detalle_pedido d
JOIN staging_jardineria.trf_pedido p ON p.ID_pedido = d.ID_pedido
ORDER BY d.ID_pedido, d.numero_linea;

-- ===== VALIDACIONES =====

-- EA3_02_validacion.sql

USE staging_jardineria;

-- 1. Resultado de la extraccion
SELECT tabla, filas_origen, filas_staging, resultado
FROM log_extraccion
WHERE id > (SELECT MAX(id) - 5 FROM log_extraccion);

-- 2. Comparacion del contenido (suma de control por tabla): deben ser iguales
SELECT 'categoria_producto' AS tabla,
  (SELECT SUM(CRC32(CONCAT_WS('|', Id_Categoria, Desc_Categoria))) FROM jardineria.Categoria_producto) AS control_origen,
  (SELECT SUM(CRC32(CONCAT_WS('|', Id_Categoria, Desc_Categoria))) FROM stg_categoria_producto) AS control_staging
UNION ALL SELECT 'producto',
  (SELECT SUM(CRC32(CONCAT_WS('|', ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor))) FROM jardineria.producto),
  (SELECT SUM(CRC32(CONCAT_WS('|', ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor))) FROM stg_producto)
UNION ALL SELECT 'cliente',
  (SELECT SUM(CRC32(CONCAT_WS('|', ID_cliente, nombre_cliente, ciudad, region, pais, limite_credito))) FROM jardineria.cliente),
  (SELECT SUM(CRC32(CONCAT_WS('|', ID_cliente, nombre_cliente, ciudad, region, pais, limite_credito))) FROM stg_cliente)
UNION ALL SELECT 'pedido',
  (SELECT SUM(CRC32(CONCAT_WS('|', ID_pedido, fecha_pedido, estado, ID_cliente))) FROM jardineria.pedido),
  (SELECT SUM(CRC32(CONCAT_WS('|', ID_pedido, fecha_pedido, estado, ID_cliente))) FROM stg_pedido)
UNION ALL SELECT 'detalle_pedido',
  (SELECT SUM(CRC32(CONCAT_WS('|', ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea))) FROM jardineria.detalle_pedido),
  (SELECT SUM(CRC32(CONCAT_WS('|', ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea))) FROM stg_detalle_pedido);

-- 3. Totales del negocio
SELECT 'unidades vendidas' AS control,
  (SELECT SUM(cantidad) FROM jardineria.detalle_pedido) AS origen,
  (SELECT SUM(cantidad) FROM stg_detalle_pedido) AS staging
UNION ALL SELECT 'valor de las lineas',
  (SELECT SUM(cantidad * precio_unidad) FROM jardineria.detalle_pedido),
  (SELECT SUM(cantidad * precio_unidad) FROM stg_detalle_pedido);


-- EA3_03_validacion.sql

USE staging_jardineria;

-- 1. Antes y despues de la transformacion
SELECT 'categoria_producto' AS tabla, (SELECT COUNT(*) FROM stg_categoria_producto) AS antes, (SELECT COUNT(*) FROM trf_categoria_producto) AS despues
UNION ALL SELECT 'producto', (SELECT COUNT(*) FROM stg_producto), (SELECT COUNT(*) FROM trf_producto)
UNION ALL SELECT 'cliente', (SELECT COUNT(*) FROM stg_cliente), (SELECT COUNT(*) FROM trf_cliente)
UNION ALL SELECT 'pedido', (SELECT COUNT(*) FROM stg_pedido), (SELECT COUNT(*) FROM trf_pedido)
UNION ALL SELECT 'detalle_pedido', (SELECT COUNT(*) FROM stg_detalle_pedido), (SELECT COUNT(*) FROM trf_detalle_pedido);

-- 2. Registros apartados y su motivo
SELECT tabla_origen, motivo, COUNT(*) AS cantidad
FROM rechazo_registros GROUP BY tabla_origen, motivo;

-- 3. Los problemas de la preparacion ya no deben existir
SELECT 'Pedidos con cliente inexistente' AS problema, COUNT(*) AS cantidad
FROM trf_pedido p LEFT JOIN trf_cliente c ON c.ID_cliente = p.ID_cliente WHERE c.ID_cliente IS NULL
UNION ALL SELECT 'Lineas con pedido inexistente', COUNT(*)
FROM trf_detalle_pedido d LEFT JOIN trf_pedido p ON p.ID_pedido = d.ID_pedido WHERE p.ID_pedido IS NULL
UNION ALL SELECT 'Clientes con nombre repetido', COUNT(*)
FROM (SELECT nombre_cliente FROM trf_cliente GROUP BY nombre_cliente HAVING COUNT(*) > 1) x
UNION ALL SELECT 'Textos con tildes danadas', COUNT(*)
FROM (SELECT nombre AS t FROM trf_producto UNION ALL SELECT Desc_Categoria FROM trf_categoria_producto
      UNION ALL SELECT nombre_cliente FROM trf_cliente UNION ALL SELECT region FROM trf_cliente) z
WHERE HEX(t) LIKE '%C383%' OR HEX(t) LIKE '%C382%';

-- 4. Ejemplos de textos corregidos (antes y despues)
SELECT s.nombre AS antes, t.nombre AS despues
FROM stg_producto s JOIN trf_producto t ON t.ID_producto = s.ID_producto
WHERE s.nombre <> t.nombre LIMIT 8;

-- 5. Paises normalizados
SELECT pais, COUNT(*) AS clientes FROM trf_cliente GROUP BY pais;


-- EA3_04_validacion.sql

USE jardineria_dm_final;

-- A) Conteos y sumas de control contra trf_
SELECT 'Dim_Tiempo (filas)' AS control,
  (SELECT COUNT(*) FROM Dim_Tiempo) AS data_mart,
  (SELECT COUNT(DISTINCT fecha_pedido) FROM staging_jardineria.trf_pedido) AS origen_trf
UNION ALL
SELECT 'Dim_Producto (filas)',
  (SELECT COUNT(*) FROM Dim_Producto),
  (SELECT COUNT(*) FROM staging_jardineria.trf_producto)
UNION ALL
SELECT 'Dim_Cliente (filas)',
  (SELECT COUNT(*) FROM Dim_Cliente),
  (SELECT COUNT(*) FROM staging_jardineria.trf_cliente)
UNION ALL
SELECT 'Fact_Ventas (filas)',
  (SELECT COUNT(*) FROM Fact_Ventas),
  (SELECT COUNT(*) FROM staging_jardineria.trf_detalle_pedido)
UNION ALL
SELECT 'Suma Cantidad',
  (SELECT SUM(Cantidad) FROM Fact_Ventas),
  (SELECT SUM(cantidad) FROM staging_jardineria.trf_detalle_pedido)
UNION ALL
SELECT 'Suma Total_Linea',
  (SELECT SUM(Total_Linea) FROM Fact_Ventas),
  (SELECT SUM(total_linea) FROM staging_jardineria.trf_detalle_pedido)
UNION ALL
SELECT 'CRC32 Fact (pedido|producto|cantidad)',
  (SELECT SUM(CRC32(CONCAT_WS('|',ID_Pedido,ID_Producto,Cantidad))) FROM Fact_Ventas),
  (SELECT SUM(CRC32(CONCAT_WS('|',ID_pedido,ID_producto,cantidad))) FROM staging_jardineria.trf_detalle_pedido);

-- B) Pregunta 1: producto más vendido (unidades)
SELECT p.Nombre,
       SUM(CASE WHEN f.Estado_Pedido <> 'Rechazado' THEN f.Cantidad ELSE 0 END) AS unidades_sin_rechazados,
       SUM(f.Cantidad) AS unidades_con_todos
FROM Fact_Ventas f
JOIN Dim_Producto p ON p.ID_Producto = f.ID_Producto
GROUP BY p.ID_Producto, p.Nombre
ORDER BY unidades_sin_rechazados DESC
LIMIT 5;

-- C) Pregunta 2: categoría con más productos
SELECT Desc_Categoria, COUNT(*) AS productos
FROM Dim_Producto
GROUP BY Id_Categoria, Desc_Categoria
ORDER BY productos DESC;

-- D) Pregunta 3: año con más ventas
SELECT t.Anio,
       SUM(CASE WHEN f.Estado_Pedido <> 'Rechazado' THEN f.Total_Linea ELSE 0 END) AS ventas_sin_rechazados,
       SUM(f.Total_Linea) AS ventas_con_todos
FROM Fact_Ventas f
JOIN Dim_Tiempo t ON t.ID_Fecha = f.ID_Fecha
GROUP BY t.Anio
ORDER BY ventas_sin_rechazados DESC;