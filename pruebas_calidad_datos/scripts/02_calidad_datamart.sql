-- =====================================================================
-- PRUEBAS DE CALIDAD DE DATOS - capa: data mart final
-- Requiere haber ejecutado antes 01_calidad_origen_staging_transformado.sql
-- Si tu data mart tiene otro nombre de base o de columnas, reemplaza
-- jardineria_dm_final y los nombres de tablas/campos (Ctrl+R).
-- =====================================================================
USE jardineria_calidad;
DELETE FROM resultado_pruebas WHERE capa = 'datamart';

INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Conciliacion','Diferencia de filas entre Fact_Ventas y trf_detalle_pedido','ERROR',
  ABS((SELECT COUNT(*) FROM jardineria_dm_final.Fact_Ventas) - (SELECT COUNT(*) FROM staging_jardineria.trf_detalle_pedido));
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Conciliacion','Diferencia de unidades vendidas contra trf_detalle_pedido','ERROR',
  ABS((SELECT SUM(Cantidad) FROM jardineria_dm_final.Fact_Ventas) - (SELECT SUM(cantidad) FROM staging_jardineria.trf_detalle_pedido));
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Conciliacion','Diferencia del valor total contra trf_detalle_pedido','ERROR',
  ABS((SELECT SUM(Total_Linea) FROM jardineria_dm_final.Fact_Ventas) - (SELECT SUM(total_linea) FROM staging_jardineria.trf_detalle_pedido));
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Conciliacion','Diferencia de filas de dimensiones (producto y cliente) contra trf_','ERROR',
  ABS((SELECT COUNT(*) FROM jardineria_dm_final.Dim_Producto) - (SELECT COUNT(*) FROM staging_jardineria.trf_producto))
  + ABS((SELECT COUNT(*) FROM jardineria_dm_final.Dim_Cliente) - (SELECT COUNT(*) FROM staging_jardineria.trf_cliente));

INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Integridad','Hechos con fecha inexistente en Dim_Tiempo','ERROR',COUNT(*)
FROM jardineria_dm_final.Fact_Ventas f LEFT JOIN jardineria_dm_final.Dim_Tiempo t ON t.ID_Fecha=f.ID_Fecha WHERE t.ID_Fecha IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Integridad','Hechos con producto inexistente en Dim_Producto','ERROR',COUNT(*)
FROM jardineria_dm_final.Fact_Ventas f LEFT JOIN jardineria_dm_final.Dim_Producto p ON p.ID_Producto=f.ID_Producto WHERE p.ID_Producto IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Integridad','Hechos con cliente inexistente en Dim_Cliente','ERROR',COUNT(*)
FROM jardineria_dm_final.Fact_Ventas f LEFT JOIN jardineria_dm_final.Dim_Cliente c ON c.ID_Cliente=f.ID_Cliente WHERE c.ID_Cliente IS NULL;

INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Completitud','Hechos con llaves o medidas nulas','ERROR',COUNT(*)
FROM jardineria_dm_final.Fact_Ventas
WHERE ID_Fecha IS NULL OR ID_Producto IS NULL OR ID_Cliente IS NULL OR Cantidad IS NULL OR Precio_Unidad IS NULL OR Total_Linea IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Exactitud','Total_Linea distinto de Cantidad por Precio_Unidad','ERROR',COUNT(*)
FROM jardineria_dm_final.Fact_Ventas WHERE Total_Linea <> Cantidad*Precio_Unidad;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Validez','Estado de pedido fuera de la lista permitida','ERROR',COUNT(*)
FROM jardineria_dm_final.Fact_Ventas WHERE Estado_Pedido NOT IN ('Entregado','Pendiente','Rechazado');
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Validez','Cantidad menor o igual a 0 en hechos','ERROR',COUNT(*)
FROM jardineria_dm_final.Fact_Ventas WHERE Cantidad <= 0;

INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Unicidad','Clientes repetidos en Dim_Cliente','ERROR',COUNT(*)
FROM (SELECT 1 FROM jardineria_dm_final.Dim_Cliente GROUP BY Nombre_Cliente, Ciudad, Pais HAVING COUNT(*)>1) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Unicidad','Productos repetidos en Dim_Producto (mismo ID)','ERROR',COUNT(*)
FROM (SELECT 1 FROM jardineria_dm_final.Dim_Producto GROUP BY ID_Producto HAVING COUNT(*)>1) x;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Consistencia','Dim_Tiempo con ID_Fecha, Anio o Mes que no coinciden con la fecha','ERROR',COUNT(*)
FROM jardineria_dm_final.Dim_Tiempo
WHERE ID_Fecha <> CAST(DATE_FORMAT(Fecha,'%Y%m%d') AS UNSIGNED) OR Anio <> YEAR(Fecha) OR Mes <> MONTH(Fecha);
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Formato','Textos con tildes danadas en las dimensiones','ERROR',COUNT(*)
FROM (SELECT Nombre t FROM jardineria_dm_final.Dim_Producto UNION ALL SELECT Desc_Categoria FROM jardineria_dm_final.Dim_Producto
      UNION ALL SELECT Nombre_Cliente FROM jardineria_dm_final.Dim_Cliente UNION ALL SELECT Region FROM jardineria_dm_final.Dim_Cliente) z
WHERE HEX(t) LIKE '%C383%' OR HEX(t) LIKE '%C382%';

INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Consistencia','Productos sin ninguna venta','AVISO',COUNT(*)
FROM jardineria_dm_final.Dim_Producto p LEFT JOIN (SELECT DISTINCT ID_Producto FROM jardineria_dm_final.Fact_Ventas) f ON f.ID_Producto=p.ID_Producto WHERE f.ID_Producto IS NULL;
INSERT INTO resultado_pruebas (capa, dimension, prueba, tipo, encontrado)
SELECT 'datamart','Consistencia','Clientes sin ninguna venta','AVISO',COUNT(*)
FROM jardineria_dm_final.Dim_Cliente c LEFT JOIN (SELECT DISTINCT ID_Cliente FROM jardineria_dm_final.Fact_Ventas) f ON f.ID_Cliente=c.ID_Cliente WHERE f.ID_Cliente IS NULL;

UPDATE resultado_pruebas SET estado = CASE WHEN encontrado = 0 THEN 'OK' WHEN tipo = 'AVISO' THEN 'AVISO' ELSE 'FALLA' END
WHERE capa = 'datamart';
