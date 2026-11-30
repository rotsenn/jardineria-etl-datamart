USE jardineria_calidad;

-- Resumen por capa
SELECT capa, SUM(estado='OK') AS ok, SUM(estado='AVISO') AS avisos, SUM(estado='FALLA') AS fallas, COUNT(*) AS pruebas
FROM resultado_pruebas GROUP BY capa
ORDER BY FIELD(capa,'origen','staging','transformado','datamart');

-- Detalle de lo que fallo o requiere revision (origen y staging se espera que fallen: son los errores originales)
SELECT capa, dimension, prueba, encontrado, estado
FROM resultado_pruebas WHERE estado <> 'OK'
ORDER BY FIELD(capa,'origen','staging','transformado','datamart'), id;
