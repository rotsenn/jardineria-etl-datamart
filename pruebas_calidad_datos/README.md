# Pruebas de calidad de datos

Cada prueba cuenta los registros que incumplen una regla y guarda el resultado en la tabla
`jardineria_calidad.resultado_pruebas` (estado OK, AVISO o FALLA).

| Script | Qué hace |
|---|---|
| `scripts/01_calidad_origen_staging_transformado.sql` | Pruebas sobre el origen, Staging y las tablas transformadas |
| `scripts/02_calidad_datamart.sql` | Pruebas sobre el data mart final (cambiar el nombre de la base si es distinto) |
| `scripts/03_resumen.sql` | Resumen por capa y detalle de lo que falló |

Dimensiones evaluadas: integridad referencial, unicidad, validez, completitud, formato, consistencia, exactitud y conciliación entre capas.

Resultado esperado: el origen y Staging muestran los errores originales; la capa transformada y el data mart quedan sin fallas.
`resultados/` guarda las capturas de la ejecución.
