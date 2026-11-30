DROP DATABASE IF EXISTS staging_jardineria;
CREATE DATABASE staging_jardineria CHARACTER SET utf8mb4;
USE staging_jardineria;

CREATE TABLE stg_categoria_producto (
  Id_Categoria INT,
  Desc_Categoria VARCHAR(50),
  fecha_carga DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_producto (
  ID_producto VARCHAR(15),
  nombre VARCHAR(70),
  Categoria INT,
  dimensiones VARCHAR(25),
  proveedor VARCHAR(50),
  precio_venta DECIMAL(15,2),
  precio_proveedor DECIMAL(15,2),
  fecha_carga DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_cliente (
  ID_cliente INT,
  nombre_cliente VARCHAR(50),
  ciudad VARCHAR(50),
  region VARCHAR(50),
  pais VARCHAR(50),
  limite_credito DECIMAL(15,2),
  fecha_carga DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_pedido (
  ID_pedido INT,
  fecha_pedido DATE,
  estado VARCHAR(15),
  ID_cliente INT,
  fecha_carga DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE stg_detalle_pedido (
  ID_pedido INT,
  ID_producto VARCHAR(15),
  cantidad INT,
  precio_unidad DECIMAL(15,2),
  numero_linea SMALLINT,
  fecha_carga DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Carga desde jardineria


INSERT INTO stg_categoria_producto (Id_Categoria, Desc_Categoria)
SELECT Id_Categoria, Desc_Categoria
FROM jardineria.Categoria_producto;

INSERT INTO stg_producto
 (ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor)
SELECT ID_producto, nombre, Categoria, dimensiones, proveedor, precio_venta, precio_proveedor
FROM jardineria.producto;

INSERT INTO stg_cliente
 (ID_cliente, nombre_cliente, ciudad, region, pais, limite_credito)
SELECT ID_cliente, nombre_cliente, ciudad, region, pais, limite_credito
FROM jardineria.cliente;

INSERT INTO stg_pedido (ID_pedido, fecha_pedido, estado, ID_cliente)
SELECT ID_pedido, fecha_pedido, estado, ID_cliente
FROM jardineria.pedido;

INSERT INTO stg_detalle_pedido
 (ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea)
SELECT ID_pedido, ID_producto, cantidad, precio_unidad, numero_linea
FROM jardineria.detalle_pedido;
